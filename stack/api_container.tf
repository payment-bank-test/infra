# La API como imagen de contenedor. El CI de `api` publica la imagen y actualiza la función.

#trivy:ignore:AVD-AWS-0017 Registros sin datos de compradores; una clave KMS propia cuesta y añade gestión.
resource "aws_cloudwatch_log_group" "api_container" { # nosemgrep: terraform.aws.security.aws-cloudwatch-log-group-unencrypted.aws-cloudwatch-log-group-unencrypted
  name              = "/aws/lambda/${var.name}-api-container"
  retention_in_days = 14
}

#trivy:ignore:AVD-AWS-0066 Sin trazas distribuidas: una sola función y los registros bastan.
resource "aws_lambda_function" "api_container" { # nosemgrep: terraform.aws.security.aws-lambda-x-ray-tracing-not-active.aws-lambda-x-ray-tracing-not-active
  function_name = "${var.name}-api-container"
  role          = aws_iam_role.api.arn
  package_type  = "Image"
  image_uri     = "${aws_ecr_repository.api.repository_url}:${var.initial_image_tag}"
  architectures = ["arm64"]
  memory_size   = 512
  timeout       = 15

  # Nombres de tablas, tarifas y la ruta de los secretos, nunca su valor.
  environment { # nosemgrep: terraform.aws.security.aws-lambda-environment-unencrypted.aws-lambda-environment-unencrypted
    variables = local.api_environment
  }

  depends_on = [
    aws_cloudwatch_log_group.api_container, aws_iam_role_policy.api_logs, aws_iam_role_policy.api_data,
    aws_iam_role_policy.api_secrets, aws_ecr_repository_policy.api,
  ]

  # Las siguientes imágenes las pone el despliegue.
  lifecycle {
    ignore_changes = [image_uri]
  }
}

resource "aws_lambda_permission" "api_gateway_container" {
  statement_id  = "AllowApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api_container.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.api.execution_arn}/*"
}
