output "domain_identity_arn" {
  description = "ARN of the SES domain identity"
  value       = aws_sesv2_email_identity.domain.arn
}

output "recipient_identity_arns" {
  description = "ARNs of the verified recipient email identities"
  value       = [for identity in aws_sesv2_email_identity.recipient : identity.arn]
}

output "configuration_set_name" {
  description = "Name of the SES configuration set"
  value       = aws_sesv2_configuration_set.main.configuration_set_name
}

output "configuration_set_arn" {
  description = "ARN of the SES configuration set"
  value       = aws_sesv2_configuration_set.main.arn
}

output "events_topic_arn" {
  description = "SNS topic that receives bounce and complaint events"
  value       = aws_sns_topic.ses_events.arn
}
