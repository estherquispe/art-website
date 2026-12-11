variable "domain_name" {
  description = "Domain that sends email (its Route 53 hosted zone must already exist)"
  type        = string
}

variable "mail_from_subdomain" {
  description = "Subdomain used as the custom MAIL FROM (bounce) domain, e.g. \"mail\" -> mail.<domain>"
  type        = string
  default     = "mail"
}

variable "configuration_set_name" {
  description = "Name of the SES configuration set (also used for the SNS topic name)"
  type        = string
}

variable "dmarc_policy" {
  description = "DMARC policy: none (only monitor), quarantine (send to spam) or reject"
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "quarantine", "reject"], var.dmarc_policy)
    error_message = "dmarc_policy must be none, quarantine or reject."
  }
}

variable "dmarc_report_email" {
  description = "Address for DMARC aggregate reports (rua), or null for none. An address outside the domain only gets reports if its domain authorizes it"
  type        = string
  default     = null
}

variable "notification_email" {
  description = "Address subscribed to bounce/complaint notifications, or null for none"
  type        = string
  default     = null
}

variable "verified_recipient_emails" {
  description = "Addresses to verify as SES identities (needed to receive mail while the account is in the SES sandbox)"
  type        = list(string)
  default     = []
}
