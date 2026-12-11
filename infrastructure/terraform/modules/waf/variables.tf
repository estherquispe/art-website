variable "name" {
  description = "Name of the web ACL (letters, numbers, hyphens and underscores only)"
  type        = string
}

variable "rate_limit" {
  description = "Maximum requests one IP address can send in 5 minutes before it is blocked"
  type        = number
  default     = 1000
}

variable "api_rate_limit" {
  description = "Maximum requests to /api/ one IP address can send in 5 minutes (minimum 10), or null for no extra rule"
  type        = number
  default     = null
}
