output "web_acl_arn" {
  description = "ARN of the web ACL (attached to CloudFront through web_acl_id)"
  value       = aws_wafv2_web_acl.site.arn
}
