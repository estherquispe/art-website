# Website storage: private S3 bucket, readable only by CloudFront
module "s3" {
  source = "../../modules/s3"

  bucket_name                 = var.bucket_name
  cloudfront_distribution_arn = module.dns.cloudfront_distribution_arn
}

# Domain, TLS certificate and CloudFront distribution in front of the bucket
module "dns" {
  source = "../../modules/dns"

  domain_name                    = var.domain_name
  s3_bucket_regional_domain_name = module.s3.bucket_regional_domain_name
  web_acl_arn                    = var.enable_waf ? module.waf[0].web_acl_arn : null
  contact_api_domain             = var.enable_contact_form ? module.contact[0].function_url_domain : null
}

# AWS WAF web ACL attached to the CloudFront distribution (only when enable_waf = true).
# Covered by the CloudFront Free flat-rate plan (max 5 rules), which was subscribed
# in the console; the subscription itself is not managed by Terraform (it needs AWS provider v6).
module "waf" {
  source = "../../modules/waf"
  count  = var.enable_waf ? 1 : 0

  name           = var.web_acl_name
  api_rate_limit = var.enable_contact_form ? var.contact_api_rate_limit : null
}

# Role that GitHub Actions assumes (OIDC) to deploy the website
module "iam" {
  source = "../../modules/iam"

  role_name                   = var.deploy_role_name
  github_org                  = var.github_org
  github_owner_id             = var.github_owner_id
  github_repo                 = var.github_repo
  bucket_arn                  = module.s3.bucket_arn
  cloudfront_distribution_arn = module.dns.cloudfront_distribution_arn
}

# Amazon SES: verified domain (DKIM, custom MAIL FROM, DMARC), configuration set
# and bounce/complaint notifications
module "ses" {
  source = "../../modules/ses"

  domain_name            = var.domain_name
  configuration_set_name = "${var.project}-${var.environment}"
  dmarc_policy           = var.dmarc_policy
  notification_email     = var.notification_email
  # nonsensitive: for_each cannot use sensitive values as keys. The address only
  # appears in the local plan output and the private S3 state, never in the repo.
  verified_recipient_emails = [nonsensitive(var.contact_recipient_email)]
}

# Contact form backend: CloudFront /api/contact -> Lambda function URL -> SES
module "contact" {
  source = "../../modules/contact"
  count  = var.enable_contact_form ? 1 : 0

  function_name               = "${var.project}-contact-form"
  domain_name                 = var.domain_name
  sender_name                 = var.contact_sender_name
  sender_email                = "contact@${var.domain_name}"
  recipient_email             = var.contact_recipient_email
  ses_identity_arn            = module.ses.domain_identity_arn
  ses_recipient_identity_arns = module.ses.recipient_identity_arns
  ses_configuration_set_name  = module.ses.configuration_set_name
  ses_configuration_set_arn   = module.ses.configuration_set_arn
  cloudfront_distribution_arn = module.dns.cloudfront_distribution_arn
}

# Email alerts: CloudWatch alarms (site 5xx errors, contact form, SES reputation)
# and a monthly cost budget. Uptime itself is checked by an external monitor.
module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix                = "${var.project}-${var.environment}"
  alert_email                = var.notification_email
  cloudfront_distribution_id = module.dns.cloudfront_distribution_id
  contact_function_name      = var.enable_contact_form ? module.contact[0].function_name : null
  monthly_budget_usd         = var.monthly_budget_usd
}
