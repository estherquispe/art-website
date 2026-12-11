# Contact form backend: Lambda function behind CloudFront (POST /api/contact).
# The function URL uses AWS_IAM auth, so only the CloudFront distribution
# (signing with OAC) can call it; the WAF web ACL protects it too.

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

data "archive_file" "contact" {
  type        = "zip"
  source_file = "${path.module}/src/contact.py"
  output_path = "${path.module}/build/contact.zip"
}

resource "aws_cloudwatch_log_group" "contact" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_days
}

# ---------------------------------------------------------------------------
# Execution role: write its own logs and send email only from the sender address
# ---------------------------------------------------------------------------

resource "aws_iam_role" "contact" {
  name = "${var.function_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
        Action    = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "contact" {
  name = "${var.function_name}-policy"
  role = aws_iam_role.contact.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "WriteLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.contact.arn}:*"
      },
      {
        # In the SES sandbox, SES also checks the permission against the
        # recipient identity, so the recipient identity ARNs are included.
        Sid      = "SendContactEmail"
        Effect   = "Allow"
        Action   = ["ses:SendEmail"]
        Resource = concat([var.ses_identity_arn, var.ses_configuration_set_arn], var.ses_recipient_identity_arns)
        Condition = {
          StringEquals = {
            "ses:FromAddress" = var.sender_email
          }
        }
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Function and function URL
# ---------------------------------------------------------------------------

resource "aws_lambda_function" "contact" {
  function_name    = var.function_name
  description      = "Sends contact form messages from the website with Amazon SES"
  role             = aws_iam_role.contact.arn
  runtime          = "python3.13"
  architectures    = ["arm64"]
  handler          = "contact.handler"
  filename         = data.archive_file.contact.output_path
  source_code_hash = data.archive_file.contact.output_base64sha256
  memory_size      = 128
  timeout          = 10

  environment {
    variables = {
      SENDER            = "${var.sender_name} <${var.sender_email}>"
      RECIPIENT         = var.recipient_email
      CONFIGURATION_SET = var.ses_configuration_set_name
      ALLOWED_ORIGIN    = "https://${var.domain_name}"
    }
  }

  logging_config {
    log_format = "Text"
    log_group  = aws_cloudwatch_log_group.contact.name
  }

  depends_on = [aws_iam_role_policy.contact]
}

resource "aws_lambda_function_url" "contact" {
  function_name      = aws_lambda_function.contact.function_name
  authorization_type = "AWS_IAM"
}

# CloudFront (only this distribution) may call the function URL.
# Both permissions are required for function URLs behind OAC.
resource "aws_lambda_permission" "cloudfront_url" {
  statement_id           = "AllowCloudFrontInvokeFunctionUrl"
  action                 = "lambda:InvokeFunctionUrl"
  function_name          = aws_lambda_function.contact.function_name
  principal              = "cloudfront.amazonaws.com"
  source_arn             = var.cloudfront_distribution_arn
  function_url_auth_type = "AWS_IAM"
}

resource "aws_lambda_permission" "cloudfront_invoke" {
  statement_id  = "AllowCloudFrontInvokeFunction"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.contact.function_name
  principal     = "cloudfront.amazonaws.com"
  source_arn    = var.cloudfront_distribution_arn
}
