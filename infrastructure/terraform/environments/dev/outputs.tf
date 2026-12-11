output "website_url" {
  description = "Public URL of the website"
  value       = "https://${var.domain_name}"
}

output "bucket_name" {
  description = "S3 bucket that stores the website files"
  value       = module.s3.bucket_name
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID (CLOUDFRONT_DISTRIBUTION_ID in the deploy workflow)"
  value       = module.dns.cloudfront_distribution_id
}

output "deploy_role_arn" {
  description = "IAM role for GitHub Actions (AWS_ROLE_ARN secret in GitHub)"
  value       = module.iam.role_arn
}

output "ses_events_topic_arn" {
  description = "SNS topic with SES bounce and complaint events"
  value       = module.ses.events_topic_arn
}

output "contact_function_name" {
  description = "Contact form Lambda function (logs in /aws/lambda/<name>)"
  value       = var.enable_contact_form ? module.contact[0].function_name : null
}
