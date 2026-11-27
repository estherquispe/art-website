variable "aws_region" {
  description = "AWS region (must be us-east-1: CloudFront only uses ACM certificates from there)"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name, used in tags"
  type        = string
  default     = "art-website"
}

variable "environment" {
  description = "Environment name, used in tags"
  type        = string
  default     = "dev"
}

variable "domain_name" {
  description = "Domain of the site (its Route 53 hosted zone must already exist)"
  type        = string
  default     = "estherquispe.click"
}

variable "bucket_name" {
  description = "S3 bucket that stores the website files"
  type        = string
  default     = "estherquispe.click"
}

variable "github_org" {
  description = "GitHub user or organization that owns the repository"
  type        = string
  default     = "estherquispe"
}

variable "github_owner_id" {
  description = "Numeric ID of the GitHub user or organization (part of the OIDC subject claim)"
  type        = string
  default     = "9056027"
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
  default     = "art-website"
}

variable "deploy_role_name" {
  description = "Name of the IAM role assumed by GitHub Actions"
  type        = string
  default     = "github-actions-website-deploy"
}

variable "enable_waf" {
  description = "Create the AWS WAF web ACL and attach it to CloudFront. Off by default: on pay-as-you-go pricing it costs about $9/month ($0 on the CloudFront Free flat-rate plan)"
  type        = bool
  default     = false
}
