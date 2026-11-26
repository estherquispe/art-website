variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "bucket_name" {
  description = "S3 bucket name the deploy role can sync to"
  type        = string
  default     = "estherquispe.click"
}

variable "github_org" {
  description = "GitHub organization or user that owns the repository"
  type        = string
  default     = "estherquispe"
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
  default     = "art-website"
}

variable "role_name" {
  description = "Name of the IAM role assumed by GitHub Actions via OIDC"
  type        = string
  default     = "github-actions-website-deploy"
}

variable "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution the deploy role can invalidate (output of the dns module)"
  type        = string
  default     = "ERD1C4KXWTGT8"
}
