variable "domain_name" {
  description = "Domain name of the site (its Route 53 hosted zone must already exist)"
  type        = string
}

variable "s3_bucket_regional_domain_name" {
  description = "Regional domain name of the S3 bucket used as the CloudFront origin"
  type        = string
}

variable "web_acl_arn" {
  description = "ARN of the AWS WAF web ACL (CLOUDFRONT scope) attached to the distribution, or null for none"
  type        = string
  default     = null
}

variable "contact_api_domain" {
  description = "Host name of the contact form Lambda function URL, served at /api/*; null to leave it out"
  type        = string
  default     = null
}
