variable "domain_name" {
  description = "Domain name in Route 53"
  type        = string
  default     = "estherquispe.click"
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "s3_bucket_regional_domain_name" {
  description = "Regional domain name of the S3 bucket (from s3 module output)"
  type        = string
  default     = "estherquispe.click.s3.us-east-1.amazonaws.com"
}
