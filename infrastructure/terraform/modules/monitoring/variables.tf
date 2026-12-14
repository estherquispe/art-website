variable "name_prefix" {
  description = "Prefix for the SNS topic, alarm and budget names, e.g. art-website-dev"
  type        = string
}

variable "alert_email" {
  description = "Address that receives the alarm and budget emails, or null for none (the alarms still exist and show in the console)"
  type        = string
  default     = null
  sensitive   = true
}

variable "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution to watch"
  type        = string
}

variable "cloudfront_5xx_threshold" {
  description = "Number of 5xx responses in 5 minutes that triggers the alarm. A count, not a rate: with little traffic, one error would already be a high rate"
  type        = number
  default     = 5
}

variable "contact_function_name" {
  description = "Name of the contact form Lambda function, or null when the contact form is disabled"
  type        = string
  default     = null
}

variable "monthly_budget_usd" {
  description = "Monthly AWS cost budget in USD, or null for no budget. Emails at 80% of the actual cost and when the forecast passes 100%"
  type        = number
  default     = 5
  nullable    = true
}
