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
