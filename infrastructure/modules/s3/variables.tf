variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
  default     = "estherquispe.click"
}

variable "domain_name" {
  description = "Domain name"
  type        = string
  default     = "estherquispe.click"
}


variable "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution allowed to read the bucket (output of the dns module)"
  type        = string
  default     = "ERD1C4KXWTGT8"
}
