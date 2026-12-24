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

# La API solo lee el catálogo. Reservar stock llegará con el pago, con su propio permiso.
data "aws_iam_policy_document" "api_data" {
  statement {
    actions   = ["dynamodb:GetItem", "dynamodb:Scan"]
    resources = [aws_dynamodb_table.products.arn]
  }
}

resource "aws_iam_role_policy" "api_data" {
  name   = "data"
  role   = aws_iam_role.api.id
  policy = data.aws_iam_policy_document.api_data.json
}
