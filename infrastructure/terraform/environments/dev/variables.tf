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
  description = "Manage the AWS WAF web ACL attached to CloudFront. Must stay true while the distribution is on the CloudFront Free flat-rate plan (the plan requires a web ACL and covers its cost). Only set false after switching back to pay-as-you-go, where WAF costs about $9/month"
  type        = bool
  default     = true
}

variable "web_acl_name" {
  description = "Name of the web ACL. It is the one CloudFront created when the distribution was subscribed to the Free plan (2026-11-30); changing it would replace the web ACL"
  type        = string
  default     = "CreatedByCloudFront-fac765c6"
}
