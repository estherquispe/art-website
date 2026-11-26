output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution (used by the deploy workflow to invalidate the cache)"
  value       = aws_cloudfront_distribution.site.id
}

output "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution"
  value       = aws_cloudfront_distribution.site.arn
}

output "cloudfront_domain_name" {
  description = "Domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.site.domain_name
}

output "acm_certificate_arn" {
  description = "ARN of the ACM certificate for the site"
  value       = aws_acm_certificate.site.arn
}
