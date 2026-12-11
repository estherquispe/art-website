# Route 53 hosted zone (must already exist)
data "aws_route53_zone" "site" {
  name         = var.domain_name
  private_zone = false
}

# Alias record to CloudFront distribution
resource "aws_route53_record" "site" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }

  depends_on = [aws_cloudfront_distribution.site]
}

# ACM certificate for the site (must be in us-east-1 for CloudFront)
resource "aws_acm_certificate" "site" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# DNS validation records
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.site.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = data.aws_route53_zone.site.zone_id
}

resource "aws_acm_certificate_validation" "site" {
  certificate_arn         = aws_acm_certificate.site.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}


# Origin Access Control: CloudFront signs its requests to the private S3 bucket
resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.domain_name}-s3"
  description                       = "CloudFront access to the private S3 bucket for ${var.domain_name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# AWS managed cache policy (replaces the deprecated forwarded_values block)
data "aws_cloudfront_cache_policy" "caching_optimized" {
  name = "Managed-CachingOptimized"
}

# AWS managed security headers policy (HSTS, X-Frame-Options SAMEORIGIN,
# X-Content-Type-Options nosniff, Referrer-Policy, X-XSS-Protection).
# A custom policy is only allowed on the CloudFront Business plan and higher,
# so the Free flat-rate plan needs a managed one. The Content-Security-Policy
# is set in website/index.html with a <meta> tag instead.
data "aws_cloudfront_response_headers_policy" "security" {
  name = "Managed-SecurityHeadersPolicy"
}

# --- Contact form API (/api/*), only when contact_api_domain is set ---

# OAC for the Lambda function URL: CloudFront signs requests with SigV4, so the
# function URL (AWS_IAM auth) only accepts calls from this distribution
resource "aws_cloudfront_origin_access_control" "api" {
  count = var.contact_api_domain == null ? 0 : 1

  name                              = "${var.domain_name}-lambda"
  description                       = "CloudFront access to the contact form Lambda function URL"
  origin_access_control_origin_type = "lambda"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# AWS managed policies (custom ones need the Business plan or higher)
data "aws_cloudfront_cache_policy" "caching_disabled" {
  name = "Managed-CachingDisabled"
}

data "aws_cloudfront_origin_request_policy" "all_viewer_except_host" {
  name = "Managed-AllViewerExceptHostHeader"
}

# CloudFront distribution in front of the private S3 bucket
resource "aws_cloudfront_distribution" "site" {
  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html"
  aliases             = [var.domain_name]
  web_acl_id          = var.web_acl_arn

  origin {
    domain_name              = var.s3_bucket_regional_domain_name
    origin_id                = "s3-bucket"
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
  }

  dynamic "origin" {
    for_each = var.contact_api_domain == null ? [] : [var.contact_api_domain]

    content {
      domain_name              = origin.value
      origin_id                = "contact-api"
      origin_access_control_id = aws_cloudfront_origin_access_control.api[0].id

      custom_origin_config {
        http_port              = 80
        https_port             = 443
        origin_protocol_policy = "https-only"
        origin_ssl_protocols   = ["TLSv1.2"]
      }
    }
  }

  # POST /api/contact goes to the Lambda function, never cached
  dynamic "ordered_cache_behavior" {
    for_each = var.contact_api_domain == null ? [] : ["/api/*"]

    content {
      path_pattern               = ordered_cache_behavior.value
      target_origin_id           = "contact-api"
      allowed_methods            = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
      cached_methods             = ["GET", "HEAD"]
      cache_policy_id            = data.aws_cloudfront_cache_policy.caching_disabled.id
      origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.all_viewer_except_host.id
      response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security.id
      viewer_protocol_policy     = "https-only"
      compress                   = true
    }
  }

  default_cache_behavior {
    allowed_methods            = ["GET", "HEAD", "OPTIONS"]
    cached_methods             = ["GET", "HEAD"]
    target_origin_id           = "s3-bucket"
    cache_policy_id            = data.aws_cloudfront_cache_policy.caching_optimized.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security.id
    viewer_protocol_policy     = "redirect-to-https"
    compress                   = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.site.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }
}
