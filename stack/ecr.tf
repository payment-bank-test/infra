# Imágenes de la API. El CI de `api` las publica; Lambda las lee.

resource "aws_ecr_repository" "api" { # nosemgrep: terraform.aws.security.aws-ecr-repository-encryption.aws-ecr-repository-encryption
  name                 = "${var.name}-api"
  image_tag_mutability = "IMMUTABLE" # una etiqueta no se reescribe: se sabe qué commit corre

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_ecr_lifecycle_policy" "api" {
  repository = aws_ecr_repository.api.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Conservar las 10 últimas."
      selection    = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 10 }
      action       = { type = "expire" }
    }]
  })
}

data "aws_iam_policy_document" "api_images" {
  statement {
    actions = ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }

    # Solo cuando Lambda actúa por una función de esta API.
    condition {
      test     = "StringLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:lambda:${var.region}:${data.aws_caller_identity.current.account_id}:function:${var.name}-api*"]
    }
  }
}

resource "aws_ecr_repository_policy" "api" {
  repository = aws_ecr_repository.api.name
  policy     = data.aws_iam_policy_document.api_images.json
}
