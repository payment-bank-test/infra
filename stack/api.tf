# Lambda y su puerta de entrada. El código lo publica el repo `api`: aquí solo va un relleno para crear la función.

data "archive_file" "placeholder" {
  type                    = "zip"
  source_content          = file("${path.module}/placeholder/index.js.tftpl")
  source_content_filename = "index.js"
  output_path             = "${path.module}/.terraform/placeholder.zip"
}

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

#trivy:ignore:AVD-AWS-0017 Registros sin datos de compradores; una clave KMS propia cuesta y añade gestión.
resource "aws_cloudwatch_log_group" "api" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/${var.name}-api"
  retention_in_days = 14
}

data "aws_iam_policy_document" "api_logs" {
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.api.arn}:*"]
  }
}

resource "aws_iam_role_policy" "api_logs" {
  name   = "logs"
  role   = aws_iam_role.api.id
  policy = data.aws_iam_policy_document.api_logs.json
}

#trivy:ignore:AVD-AWS-0066 Sin trazas distribuidas: una sola función y los registros bastan.
resource "aws_lambda_function" "api" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name    = "${var.name}-api"
  role             = aws_iam_role.api.arn
  runtime          = "nodejs24.x"
  handler          = "index.handler"
  architectures    = ["arm64"]
  memory_size      = 512
  timeout          = 15
  filename         = data.archive_file.placeholder.output_path
  source_code_hash = data.archive_file.placeholder.output_base64sha256

  # Nombres de tablas, tarifas y la ruta de los secretos, nunca su valor: basta el cifrado por defecto de AWS.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = {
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

  depends_on = [aws_cloudwatch_log_group.api, aws_iam_role_policy.api_logs, aws_iam_role_policy.api_data, aws_iam_role_policy.api_secrets]

  lifecycle {
    ignore_changes = [filename, source_code_hash]
  }
}

resource "aws_apigatewayv2_api" "api" {
  name          = "${var.name}-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "api" {
  api_id                 = aws_apigatewayv2_api.api.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.api.invoke_arn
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

resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.api.execution_arn}/*"
}
