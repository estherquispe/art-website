output "acm_certificate_arn" {
  description = "ARN of the ACM certificate for the site"
  value       = aws_acm_certificate.site.arn
}

output "acm_certificate_status" {
  description = "Status of the ACM certificate"
  value       = aws_acm_certificate.site.status
}

