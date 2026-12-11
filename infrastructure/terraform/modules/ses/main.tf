# Amazon SES: lets the domain send email (used by the contact form).
# All DNS records go into the existing Route 53 hosted zone.

data "aws_route53_zone" "site" {
  name         = var.domain_name
  private_zone = false
}

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# ---------------------------------------------------------------------------
# Domain identity with Easy DKIM
# ---------------------------------------------------------------------------

resource "aws_sesv2_email_identity" "domain" {
  email_identity         = var.domain_name
  configuration_set_name = aws_sesv2_configuration_set.main.configuration_set_name

  dkim_signing_attributes {
    next_signing_key_length = "RSA_2048_BIT"
  }
}

# The 3 DKIM CNAME records. SES signs every email with these keys, so receivers
# can check that the message really comes from this domain.
resource "aws_route53_record" "dkim" {
  count = 3

  zone_id = data.aws_route53_zone.site.zone_id
  name    = "${aws_sesv2_email_identity.domain.dkim_signing_attributes[0].tokens[count.index]}._domainkey.${var.domain_name}"
  type    = "CNAME"
  ttl     = 1800
  records = ["${aws_sesv2_email_identity.domain.dkim_signing_attributes[0].tokens[count.index]}.dkim.amazonses.com"]
}

# ---------------------------------------------------------------------------
# Custom MAIL FROM domain (mail.<domain>): makes SPF align with the domain,
# which DMARC needs, instead of using amazonses.com as the bounce domain.
# ---------------------------------------------------------------------------

locals {
  mail_from_domain = "${var.mail_from_subdomain}.${var.domain_name}"
}

resource "aws_sesv2_email_identity_mail_from_attributes" "domain" {
  email_identity         = aws_sesv2_email_identity.domain.email_identity
  mail_from_domain       = local.mail_from_domain
  behavior_on_mx_failure = "USE_DEFAULT_VALUE"

  depends_on = [aws_route53_record.mail_from_mx, aws_route53_record.mail_from_spf]
}

resource "aws_route53_record" "mail_from_mx" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = local.mail_from_domain
  type    = "MX"
  ttl     = 1800
  records = ["10 feedback-smtp.${data.aws_region.current.name}.amazonses.com"]
}

resource "aws_route53_record" "mail_from_spf" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = local.mail_from_domain
  type    = "TXT"
  ttl     = 1800
  records = ["v=spf1 include:amazonses.com -all"]
}

# ---------------------------------------------------------------------------
# DMARC: tells receivers what to do with mail that fails SPF/DKIM checks
# ---------------------------------------------------------------------------

resource "aws_route53_record" "dmarc" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = "_dmarc.${var.domain_name}"
  type    = "TXT"
  ttl     = 1800
  records = [
    var.dmarc_report_email == null
    ? "v=DMARC1; p=${var.dmarc_policy}"
    : "v=DMARC1; p=${var.dmarc_policy}; rua=mailto:${var.dmarc_report_email}"
  ]
}

# ---------------------------------------------------------------------------
# Configuration set: reputation metrics, TLS required, automatic suppression
# of addresses that bounce or complain, and bounce/complaint notifications.
# ---------------------------------------------------------------------------

resource "aws_sesv2_configuration_set" "main" {
  configuration_set_name = var.configuration_set_name

  delivery_options {
    tls_policy = "REQUIRE"
  }

  reputation_options {
    reputation_metrics_enabled = true
  }

  sending_options {
    sending_enabled = true
  }

  suppression_options {
    suppressed_reasons = ["BOUNCE", "COMPLAINT"]
  }
}

# SNS topic that receives bounce, complaint and reject events.
# Not encrypted with KMS on purpose: SES cannot publish to a topic that uses the
# AWS managed key (alias/aws/sns), and a customer managed key costs $1/month.
# The events hold no secrets (only addresses and SMTP status codes).
resource "aws_sns_topic" "ses_events" {
  name = "${var.configuration_set_name}-events"
}

resource "aws_sns_topic_policy" "ses_events" {
  arn = aws_sns_topic.ses_events.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowSESPublish"
        Effect    = "Allow"
        Principal = { Service = "ses.amazonaws.com" }
        Action    = "SNS:Publish"
        Resource  = aws_sns_topic.ses_events.arn
        Condition = {
          StringEquals = {
            "AWS:SourceAccount" = data.aws_caller_identity.current.account_id
          }
          StringLike = {
            "AWS:SourceArn" = "arn:aws:ses:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:configuration-set/${var.configuration_set_name}"
          }
        }
      }
    ]
  })
}

resource "aws_sesv2_configuration_set_event_destination" "sns" {
  configuration_set_name = aws_sesv2_configuration_set.main.configuration_set_name
  event_destination_name = "bounces-and-complaints"

  event_destination {
    enabled              = true
    matching_event_types = ["BOUNCE", "COMPLAINT", "REJECT", "RENDERING_FAILURE"]

    sns_destination {
      topic_arn = aws_sns_topic.ses_events.arn
    }
  }

  depends_on = [aws_sns_topic_policy.ses_events]
}

# Email subscription: AWS sends a confirmation email that must be clicked once
resource "aws_sns_topic_subscription" "ses_events_email" {
  count = var.notification_email == null ? 0 : 1

  topic_arn = aws_sns_topic.ses_events.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

# ---------------------------------------------------------------------------
# Recipient identities. While the account is in the SES sandbox, SES only
# delivers to verified addresses. SES emails each address a verification link.
# ---------------------------------------------------------------------------

resource "aws_sesv2_email_identity" "recipient" {
  for_each = toset(var.verified_recipient_emails)

  email_identity = each.value
}
