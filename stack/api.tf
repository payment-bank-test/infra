# Rol, puerta de entrada y configuración de la API. La función está en `api_container.tf`.

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "api" {
  name               = "${var.name}-api"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

data "aws_iam_policy_document" "api_logs" {
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.api_container.arn}:*"]
  }
}

resource "aws_iam_role_policy" "api_logs" {
  name   = "logs"
  role   = aws_iam_role.api.id
  policy = data.aws_iam_policy_document.api_logs.json
}

resource "aws_apigatewayv2_api" "api" {
  name          = "${var.name}-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "api" {
  api_id                 = aws_apigatewayv2_api.api.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.api_container.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "default" {
  api_id    = aws_apigatewayv2_api.api.id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.api.id}"
}

# Sin registro de acceso: así ninguna cabecera (claves de compra) queda escrita. El límite acota el coste.
#trivy:ignore:AVD-AWS-0001
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.api.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_rate_limit  = 20
    throttling_burst_limit = 40
  }
}


locals {
  api_environment = {
    PRODUCTS_TABLE        = aws_dynamodb_table.products.name
    TRANSACTIONS_TABLE    = aws_dynamodb_table.checkout["transactions"].name
    CUSTOMERS_TABLE       = aws_dynamodb_table.checkout["customers"].name
    DELIVERIES_TABLE      = aws_dynamodb_table.checkout["deliveries"].name
    IDEMPOTENCY_TABLE     = aws_dynamodb_table.checkout["idempotency"].name
    SECRETS_PREFIX        = local.secrets_prefix
    BASE_FEE_IN_CENTS     = var.base_fee_in_cents
    DELIVERY_FEE_IN_CENTS = var.delivery_fee_in_cents
    ALLOWED_ORIGINS       = "${local.web_url},${local.docs_url}"
  }
}
