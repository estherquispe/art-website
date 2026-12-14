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

# --- Email (Amazon SES) and contact form ---
# Personal addresses have no default on purpose (the repository is public):
# set them in terraform.tfvars, which is git-ignored (see terraform.tfvars).

variable "contact_recipient_email" {
  description = "Address that receives the contact form messages (verified in SES while in the sandbox)"
  type        = string
  sensitive   = true
}

variable "notification_email" {
  description = "Address that receives SES bounce/complaint notifications, CloudWatch alarms and budget alerts, or null for none"
  type        = string
  default     = null
  sensitive   = true
}

variable "enable_contact_form" {
  description = "Create the contact form Lambda and serve it at /api/* through CloudFront"
  type        = bool
  default     = true
}

variable "contact_sender_name" {
  description = "Display name in the From header of contact form emails"
  type        = string
  default     = "Art website"
}

variable "contact_api_rate_limit" {
  description = "Requests to /api/ one IP can send in 5 minutes before WAF blocks it (minimum 10), or null for no extra rule. Must stay null on the CloudFront Free plan: it rejects rate rules with a scope-down statement (WAFFeatureNotIncludedInPricingPlanException); the general RateLimitPerIP rule still applies"
  type        = number
  default     = null
  nullable    = true
}

variable "dmarc_policy" {
  description = "DMARC policy for the domain: none, quarantine or reject"
  type        = string
  default     = "none"
}

# --- Monitoring ---

# null: the account already has a budget made in the console ("My Monthly Cost
# Budget", $10, alerts at 85% and 100% actual and 100% forecast). Set a number
# here only if that one is deleted, so there are never two budgets.
variable "monthly_budget_usd" {
  description = "Monthly AWS cost budget in USD for the whole account, or null for none. Alerts go to notification_email"
  type        = number
  default     = null
  nullable    = true
}
