# Tablas de la tienda. Cada feature añade la suya.

#trivy:ignore:AVD-AWS-0025 Cifrado con la clave gestionada por AWS: una propia cuesta y el catálogo es público.
resource "aws_dynamodb_table" "products" { # nosemgrep
  name                        = "${var.name}-products"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "id"
  deletion_protection_enabled = true

  attribute {
    name = "id"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }
}

# Compras, compradores, entregas y claves de idempotencia.
locals {
  checkout_tables = {
    transactions = "id"
    customers    = "id"
    deliveries   = "id"
    idempotency  = "key_hash"
  }
}

#trivy:ignore:AVD-AWS-0025 Cifrado con la clave gestionada por AWS: una propia cuesta y añade gestión.
resource "aws_dynamodb_table" "checkout" { # nosemgrep
  for_each = local.checkout_tables

  name                        = "${var.name}-${each.key}"
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = each.value
  deletion_protection_enabled = true

  attribute {
    name = each.value
    type = "S"
  }

  # Índice disperso: solo entran las compras con un cobro por conciliar.
  dynamic "attribute" {
    for_each = each.key == "transactions" ? ["pending", "next_check_at"] : []
    content {
      name = attribute.value
      type = "S"
    }
  }

  dynamic "global_secondary_index" {
    for_each = each.key == "transactions" ? [1] : []
    content {
      name            = "pending-index"
      hash_key        = "pending"
      range_key       = "next_check_at"
      projection_type = "ALL"
    }
  }

  dynamic "ttl" {
    for_each = each.key == "idempotency" ? [1] : []
    content {
      attribute_name = "expires_at"
      enabled        = true
    }
  }

  point_in_time_recovery {
    enabled = true
  }
}

# Solo las operaciones que el código usa en cada tabla.
data "aws_iam_policy_document" "api_data" {
  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:Scan", "dynamodb:UpdateItem", "dynamodb:ConditionCheckItem"]
    resources = [aws_dynamodb_table.products.arn]
  }

  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem"]
    resources = [aws_dynamodb_table.checkout["transactions"].arn]
  }

  statement {
    actions   = ["dynamodb:Query"]
    resources = ["${aws_dynamodb_table.checkout["transactions"].arn}/index/pending-index"]
  }

  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:PutItem"]
    resources = [aws_dynamodb_table.checkout["customers"].arn]
  }

  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem"]
    resources = [aws_dynamodb_table.checkout["deliveries"].arn]
  }

  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:PutItem"]
    resources = [aws_dynamodb_table.checkout["idempotency"].arn]
  }
}

resource "aws_iam_role_policy" "api_data" {
  name   = "data"
  role   = aws_iam_role.api.id
  policy = data.aws_iam_policy_document.api_data.json
}
