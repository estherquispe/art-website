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

variable "s3_website_endpoint" {
  description = "S3 website endpoint (from s3 module output)"
  type        = string
  default     = "estherquispe.click.s3-website-us-east-1.amazonaws.com"
}

variable "s3_hosted_zone_id" {
  description = "Route 53 hosted zone ID of the S3 website endpoint"
  type        = string
  default     = "Z3AQBSTGFYJSTF"
}