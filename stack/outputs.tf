output "site_url" {
  description = "Dirección pública de la tienda."
  value       = "https://${aws_cloudfront_distribution.main.domain_name}"
}

output "api_url" {
  value = local.api_url
}

output "ecr_repository" {
  value = aws_ecr_repository.api.repository_url
}

output "docs_url" {
  value = local.docs_url
}

output "docs_bucket" {
  value = aws_s3_bucket.docs.id
}

output "docs_distribution_id" {
  value = aws_cloudfront_distribution.docs.id
}

output "web_bucket" {
  value = aws_s3_bucket.web.id
}

output "distribution_id" {
  value = aws_cloudfront_distribution.main.id
}

output "deploy_role_arns" {
  value     = { for key, role in aws_iam_role.deploy : key => role.arn }
  sensitive = true
}
