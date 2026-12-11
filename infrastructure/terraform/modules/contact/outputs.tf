output "function_name" {
  description = "Name of the contact form Lambda function"
  value       = aws_lambda_function.contact.function_name
}

output "function_url_domain" {
  description = "Host name of the function URL (CloudFront origin domain, without https:// and trailing slash)"
  value       = trimsuffix(trimprefix(aws_lambda_function_url.contact.function_url, "https://"), "/")
}
