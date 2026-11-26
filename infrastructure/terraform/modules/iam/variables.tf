variable "role_name" {
  description = "Name of the IAM role assumed by GitHub Actions via OIDC"
  type        = string
}

variable "github_org" {
  description = "GitHub user or organization that owns the repository"
  type        = string
}

variable "github_owner_id" {
  description = "Numeric ID of the GitHub user or organization (part of the OIDC subject claim)"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
}

variable "github_branch" {
  description = "Branch allowed to deploy"
  type        = string
  default     = "main"
}

variable "bucket_arn" {
  description = "ARN of the S3 bucket the role can upload to"
  type        = string
}

variable "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution the role can invalidate"
  type        = string
}
