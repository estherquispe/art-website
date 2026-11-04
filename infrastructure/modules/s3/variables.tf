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

