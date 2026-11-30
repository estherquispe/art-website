# Website storage: private S3 bucket, readable only by CloudFront
module "s3" {
  source = "../../modules/s3"

  bucket_name                 = var.bucket_name
  cloudfront_distribution_arn = module.dns.cloudfront_distribution_arn
}

# Domain, TLS certificate and CloudFront distribution in front of the bucket
module "dns" {
  source = "../../modules/dns"

  domain_name                    = var.domain_name
  s3_bucket_regional_domain_name = module.s3.bucket_regional_domain_name
  web_acl_arn                    = var.enable_waf ? module.waf[0].web_acl_arn : null
}

# AWS WAF web ACL attached to the CloudFront distribution (only when enable_waf = true).
# Covered by the CloudFront Free flat-rate plan (max 5 rules), which was subscribed
# in the console; the subscription itself is not managed by Terraform (it needs AWS provider v6).
module "waf" {
  source = "../../modules/waf"
  count  = var.enable_waf ? 1 : 0

  name = var.web_acl_name
}

# Role that GitHub Actions assumes (OIDC) to deploy the website
module "iam" {
  source = "../../modules/iam"

  role_name                   = var.deploy_role_name
  github_org                  = var.github_org
  github_owner_id             = var.github_owner_id
  github_repo                 = var.github_repo
  bucket_arn                  = module.s3.bucket_arn
  cloudfront_distribution_arn = module.dns.cloudfront_distribution_arn
}
