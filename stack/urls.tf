locals {
  web_url  = "https://${aws_cloudfront_distribution.main.domain_name}"
  api_url  = "https://${aws_cloudfront_distribution.api.domain_name}"
  docs_url = "https://${aws_cloudfront_distribution.docs.domain_name}"
}
