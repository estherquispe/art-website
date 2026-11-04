output "role_arn" {
  description = "ARN of the IAM role for GitHub Actions website deploy (set as AWS_ROLE_ARN secret)"
  value       = aws_iam_role.deploy.arn
}

output "role_name" {
  description = "Name of the IAM role"
  value       = aws_iam_role.deploy.name
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider"
  value       = data.aws_iam_openid_connect_provider.github.arn
}
