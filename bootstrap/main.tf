# Bucket donde las demás configuraciones guardan su estado de Terraform. Se crea una sola vez, con estado LOCAL: no
# puede guardar su propio estado en un bucket que aún no existe. Si el estado local se pierde, el bucket se recupera
# con `terraform import aws_s3_bucket.state <nombre>`.

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Credenciales: variable de entorno AWS_PROFILE. Nunca en archivos.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project    = "coffee-store"
      managed_by = "terraform"
      stack      = "bootstrap"
    }
  }
}

#trivy:ignore:AVD-AWS-0089 Sin bucket de registros: el acceso al estado queda en CloudTrail y no contiene datos de compradores.
resource "aws_s3_bucket" "state" {
  bucket = var.state_bucket

  # El estado es lo único que no se puede reconstruir: protegerlo de un `destroy` accidental.
  lifecycle {
    prevent_destroy = true
  }
}

# Versionado: permite recuperar un estado anterior si una operación lo corrompe.
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

#trivy:ignore:AVD-AWS-0132 SSE-S3 basta para el estado de una tienda de prueba; una clave KMS propia cuesta y añade gestión.
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Solo conexiones cifradas.
data "aws_iam_policy_document" "tls_only" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.state.arn, "${aws_s3_bucket.state.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "tls_only" {
  bucket = aws_s3_bucket.state.id
  policy = data.aws_iam_policy_document.tls_only.json

  # La política debe aplicarse después del bloqueo de acceso público.
  depends_on = [aws_s3_bucket_public_access_block.state]
}
