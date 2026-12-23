# Esqueleto de la tienda: web en S3 y API en Lambda, ambas detrás de la misma distribución de CloudFront.

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }

  backend "s3" {
    bucket       = "payment-bank-test-store-tfstate"
    key          = "stack/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}

# Credenciales: variable de entorno AWS_PROFILE. Nunca en archivos.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project    = var.name
      managed_by = "terraform"
      stack      = "app"
    }
  }
}

