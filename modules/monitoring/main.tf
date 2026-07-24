data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# ---------------------------------------------------------------------------
# KMS key for log encryption (created if none supplied)
# ISO 42001 §8.4 (AI lifecycle — log confidentiality)
# CIS AWS Foundations Benchmark 3.7 (KMS key rotation)
# ---------------------------------------------------------------------------
resource "aws_kms_key" "bedrock_logs" {
  count                   = var.kms_key_arn == null ? 1 : 0
  description             = "KMS key for Bedrock invocation log encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "RootFullAccess"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "CloudWatchLogsEncrypt"
        Effect    = "Allow"
        Principal = { Service = "logs.${data.aws_region.current.name}.amazonaws.com" }
        Action    = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
        Resource  = "*"
        Condition = {
          ArnLike = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:*"
          }
        }
      }
    ]
  })

  tags = merge(var.tags, {
    ISO42001Control = "§8.4-log-confidentiality"
  })
}

resource "aws_kms_alias" "bedrock_logs" {
  count         = var.kms_key_arn == null ? 1 : 0
  name          = "alias/bedrock-invocation-logs"
  target_key_id = aws_kms_key.bedrock_logs[0].key_id
}

locals {
  kms_key_arn = var.kms_key_arn != null ? var.kms_key_arn : aws_kms_key.bedrock_logs[0].arn
}

# ---------------------------------------------------------------------------
# CloudWatch Logs — Bedrock invocation logging
# ISO 42001 §9.1 (monitoring and measurement)
# NIST AI RMF MEASURE 2.6 (AI system evaluation — logging)
# EU AI Act Art. 12 (record-keeping for high-risk AI systems)
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "bedrock" {
  name              = var.log_group_name
  retention_in_days = var.log_retention_days
  kms_key_id        = local.kms_key_arn

  tags = merge(var.tags, {
    ISO42001Control = "§9.1-monitoring §8.4-record-keeping"
    NISTAIRMFRef    = "MEASURE-2.6"
    EUAIActRef      = "Art.12-logging"
  })
}

# ---------------------------------------------------------------------------
# IAM role for Bedrock model invocation logging
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "bedrock_logging_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["bedrock.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "bedrock_logging" {
  name               = "bedrock-invocation-logging"
  assume_role_policy = data.aws_iam_policy_document.bedrock_logging_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "bedrock_logging_cw" {
  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.bedrock.arn}:*"]
  }
}

resource "aws_iam_role_policy" "bedrock_logging" {
  name   = "bedrock-cloudwatch-logs"
  role   = aws_iam_role.bedrock_logging.id
  policy = data.aws_iam_policy_document.bedrock_logging_cw.json
}

# ---------------------------------------------------------------------------
# CloudWatch alarms
# ISO 42001 §9.1 (performance evaluation thresholds)
# NIST AI RMF MEASURE 2.5 (AI system performance — error rate)
# NIST AI RMF MEASURE 2.8 (AI system performance — latency)
# ---------------------------------------------------------------------------

# Per-model error rate alarms
resource "aws_cloudwatch_metric_alarm" "model_error_rate" {
  for_each = toset(var.model_ids)

  alarm_name        = "bedrock-error-rate-${replace(each.key, "/[^a-zA-Z0-9-]/", "-")}"
  alarm_description = "Bedrock model ${each.key} invocation error rate >= ${var.error_rate_threshold}%. ISO 42001 §9.1 performance threshold."

  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  threshold           = var.error_rate_threshold
  treat_missing_data  = "notBreaching"

  metric_query {
    id          = "error_rate"
    expression  = "100 * errors / MAX([errors, invocations])"
    label       = "Error Rate (%)"
    return_data = true
  }

  metric_query {
    id = "errors"
    metric {
      metric_name = "InvocationClientErrors"
      namespace   = "AWS/Bedrock"
      period      = 300
      stat        = "Sum"
      dimensions  = { ModelId = each.key }
    }
  }

  metric_query {
    id = "invocations"
    metric {
      metric_name = "Invocations"
      namespace   = "AWS/Bedrock"
      period      = 300
      stat        = "Sum"
      dimensions  = { ModelId = each.key }
    }
  }

  alarm_actions = var.sns_topic_arn != null ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != null ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    ISO42001Control = "§9.1-performance-monitoring"
    NISTAIRMFRef    = "MEASURE-2.5"
    ModelId         = each.key
  })
}

# Per-model latency alarm
resource "aws_cloudwatch_metric_alarm" "model_latency" {
  for_each = toset(var.model_ids)

  alarm_name          = "bedrock-latency-${replace(each.key, "/[^a-zA-Z0-9-]/", "-")}"
  alarm_description   = "Bedrock model ${each.key} P99 latency >= ${var.latency_threshold_ms}ms. ISO 42001 §9.1 performance threshold."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  metric_name         = "InvocationLatency"
  namespace           = "AWS/Bedrock"
  period              = 300
  extended_statistic  = "p99"
  threshold           = var.latency_threshold_ms
  treat_missing_data  = "notBreaching"

  dimensions = { ModelId = each.key }

  alarm_actions = var.sns_topic_arn != null ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != null ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    ISO42001Control = "§9.1-performance-monitoring"
    NISTAIRMFRef    = "MEASURE-2.8"
    ModelId         = each.key
  })
}

# Throttling alarm — surfaces when request volume exceeds account quota
resource "aws_cloudwatch_metric_alarm" "model_throttles" {
  for_each = toset(var.model_ids)

  alarm_name          = "bedrock-throttles-${replace(each.key, "/[^a-zA-Z0-9-]/", "-")}"
  alarm_description   = "Bedrock model ${each.key} is being throttled. Review quota limits."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "InvocationThrottles"
  namespace           = "AWS/Bedrock"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  treat_missing_data  = "notBreaching"

  dimensions = { ModelId = each.key }

  alarm_actions = var.sns_topic_arn != null ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    ISO42001Control = "§9.1-availability-monitoring"
    ModelId         = each.key
  })
}
