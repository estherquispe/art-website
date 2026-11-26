variable "bucket_name" {
  description = "Globally unique name of the S3 bucket that stores the website files"
  type        = string
}

variable "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution allowed to read the bucket"
  type        = string
}
