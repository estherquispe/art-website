variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
}

variable "domain_name" {
  description = "Domain of the site; only requests with Origin https://<domain> are accepted"
  type        = string
}

variable "sender_name" {
  description = "Display name in the From header"
  type        = string
}

variable "sender_email" {
  description = "From address; must belong to the verified SES domain"
  type        = string
}

variable "recipient_email" {
  description = "Address that receives the contact form messages"
  type        = string
  sensitive   = true
}

variable "ses_identity_arn" {
  description = "ARN of the SES domain identity used to send"
  type        = string
}

variable "ses_recipient_identity_arns" {
  description = "ARNs of verified recipient identities (needed while in the SES sandbox)"
  type        = list(string)
  default     = []
}

variable "ses_configuration_set_name" {
  description = "Name of the SES configuration set used for sending"
  type        = string
}

variable "ses_configuration_set_arn" {
  description = "ARN of the SES configuration set used for sending"
  type        = string
}

variable "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution allowed to call the function URL"
  type        = string
}

variable "log_retention_days" {
  description = "Days to keep the function logs"
  type        = number
  default     = 14
}
