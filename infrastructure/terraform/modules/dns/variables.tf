variable "domain_name" {
  description = "Domain name of the site (its Route 53 hosted zone must already exist)"
  type        = string
}

variable "s3_bucket_regional_domain_name" {
  description = "Regional domain name of the S3 bucket used as the CloudFront origin"
  type        = string
}
