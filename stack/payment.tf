# Llaves de la pasarela, conciliación programada y alarmas del cobro.
# Las llaves se crean a mano en Parameter Store: así no quedan en el repositorio ni en el estado.

data "aws_caller_identity" "current" {}

locals {
  secrets_prefix = "/${var.name}"
}

data "aws_iam_policy_document" "api_secrets" {
  statement {
    actions = ["ssm:GetParameters"]
    resources = [
      for path in ["payment/*", "token-secret"] :
      "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:parameter${local.secrets_prefix}/${path}"
    ]
  }
}

resource "aws_iam_role_policy" "api_secrets" {
  name   = "secrets"
  role   = aws_iam_role.api.id
  policy = data.aws_iam_policy_document.api_secrets.json
}

resource "aws_cloudwatch_event_rule" "reconcile" {
  name                = "${var.name}-reconcile"
  description         = "Concilia los cobros pendientes."
  schedule_expression = "rate(1 minute)"
}

resource "aws_cloudwatch_event_target" "reconcile" {
  rule = aws_cloudwatch_event_rule.reconcile.name
  arn  = aws_lambda_function.api_container.arn
}

resource "aws_lambda_permission" "reconcile" {
  statement_id  = "AllowSchedule"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api_container.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.reconcile.arn
}

# Sucesos que alguien tiene que mirar: la API los escribe al principio del mensaje.
resource "aws_cloudwatch_log_metric_filter" "payment_attention" {
  name           = "${var.name}-payment-attention"
  log_group_name = aws_cloudwatch_log_group.api_container.name
  pattern        = "?STUCK_TRANSACTION ?AMOUNT_MISMATCH ?LATE_CHARGE ?CHECK_FAILED"

  metric_transformation {
    name      = "PaymentAttention"
    namespace = var.name
    value     = "1"
  }
}

# Sin avisos por correo: se ven en la consola de CloudWatch.
locals {
  alarms = {
    payment-attention = {
      namespace  = var.name
      metric     = "PaymentAttention"
      dimensions = {}
      comparison = "GreaterThanThreshold"
      threshold  = 0
      missing    = "notBreaching"
    }
    api-errors = {
      namespace  = "AWS/Lambda"
      metric     = "Errors"
      dimensions = { FunctionName = aws_lambda_function.api_container.function_name }
      comparison = "GreaterThanThreshold"
      threshold  = 0
      missing    = "notBreaching"
    }
    # La tarea dejó de correr: sin datos también salta.
    reconcile-stopped = {
      namespace  = "AWS/Events"
      metric     = "Invocations"
      dimensions = { RuleName = aws_cloudwatch_event_rule.reconcile.name }
      comparison = "LessThanThreshold"
      threshold  = 1
      missing    = "breaching"
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "payment" {
  for_each = local.alarms

  alarm_name          = "${var.name}-${each.key}"
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  treat_missing_data  = each.value.missing
}
