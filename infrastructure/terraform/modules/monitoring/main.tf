# Alerts by email: CloudWatch alarms for the site, the contact form and SES,
# plus an AWS Budgets cost alert. All of it fits in the free tiers
# (10 CloudWatch alarms, 1,000 SNS emails a month, budget monitoring is free).
#
# This does not check that the site is up: CloudFront metrics only change when
# someone visits. An external uptime monitor does that part.
#
# CloudFront metrics only exist in us-east-1, so this module must use that region.

locals {
  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Same as the SES events topic: no customer managed key (it costs $1/month)
# and the alarm messages hold no secrets.
resource "aws_sns_topic" "alerts" {
  name = "${var.name_prefix}-alerts"
}

# Email subscription: AWS sends a confirmation email that must be clicked once
resource "aws_sns_topic_subscription" "alerts_email" {
  count = var.alert_email == null ? 0 : 1

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ---------------------------------------------------------------------------
# CloudFront: server errors (S3 origin, Lambda origin or CloudFront itself)
# ---------------------------------------------------------------------------

# CloudFront publishes rates, not counts, so the count is
# requests x 5xx rate / 100. No traffic means no data, which is not an error.
resource "aws_cloudwatch_metric_alarm" "cloudfront_5xx" {
  alarm_name          = "${var.name_prefix}-cloudfront-5xx"
  alarm_description   = "The site returned ${var.cloudfront_5xx_threshold} or more server errors (5xx) in 5 minutes"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = var.cloudfront_5xx_threshold
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  metric_query {
    id          = "errors"
    expression  = "requests * rate / 100"
    label       = "5xx responses"
    return_data = true
  }

  metric_query {
    id = "requests"

    metric {
      namespace   = "AWS/CloudFront"
      metric_name = "Requests"
      period      = 300
      stat        = "Sum"

      dimensions = {
        DistributionId = var.cloudfront_distribution_id
        Region         = "Global"
      }
    }
  }

  metric_query {
    id = "rate"

    metric {
      namespace   = "AWS/CloudFront"
      metric_name = "5xxErrorRate"
      period      = 300
      stat        = "Average"

      dimensions = {
        DistributionId = var.cloudfront_distribution_id
        Region         = "Global"
      }
    }
  }
}

# ---------------------------------------------------------------------------
# Contact form Lambda
# ---------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "contact_errors" {
  count = var.contact_function_name == null ? 0 : 1

  alarm_name          = "${var.name_prefix}-contact-errors"
  alarm_description   = "The contact form function failed: a visitor's message may not have been sent"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  dimensions = {
    FunctionName = var.contact_function_name
  }
}

resource "aws_cloudwatch_metric_alarm" "contact_throttles" {
  count = var.contact_function_name == null ? 0 : 1

  alarm_name          = "${var.name_prefix}-contact-throttles"
  alarm_description   = "The contact form function was throttled: possibly a flood of requests"
  namespace           = "AWS/Lambda"
  metric_name         = "Throttles"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  dimensions = {
    FunctionName = var.contact_function_name
  }
}

# ---------------------------------------------------------------------------
# SES sender reputation (account level). AWS may review the account at a 5%
# bounce rate or a 0.1% complaint rate, and pause sending above that.
# The values are fractions: 0.05 = 5%.
# ---------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "ses_bounce_rate" {
  alarm_name          = "${var.name_prefix}-ses-bounce-rate"
  alarm_description   = "SES bounce rate reached 5%: AWS may review or pause email sending"
  namespace           = "AWS/SES"
  metric_name         = "Reputation.BounceRate"
  statistic           = "Maximum"
  period              = 3600
  evaluation_periods  = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 0.05
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
}

resource "aws_cloudwatch_metric_alarm" "ses_complaint_rate" {
  alarm_name          = "${var.name_prefix}-ses-complaint-rate"
  alarm_description   = "SES complaint rate reached 0.1%: AWS may review or pause email sending"
  namespace           = "AWS/SES"
  metric_name         = "Reputation.ComplaintRate"
  statistic           = "Maximum"
  period              = 3600
  evaluation_periods  = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 0.001
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
}

# ---------------------------------------------------------------------------
# Monthly cost budget for the whole account. Budgets email the address
# directly (no SNS needed). Cost data updates a few times a day, so this
# warns about a trend, not a sudden spike.
# ---------------------------------------------------------------------------

resource "aws_budgets_budget" "monthly" {
  count = var.monthly_budget_usd == null || var.alert_email == null ? 0 : 1

  name         = "${var.name_prefix}-monthly"
  budget_type  = "COST"
  limit_amount = format("%.2f", var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}
