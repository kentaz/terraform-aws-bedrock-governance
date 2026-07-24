variable "model_ids" {
  description = "Bedrock model IDs to create alarms for."
  type        = list(string)
  default     = []
}

variable "log_group_name" {
  description = "CloudWatch Logs group name for Bedrock invocation logs."
  type        = string
  default     = "/aws/bedrock/invocations"
}

variable "log_retention_days" {
  description = "Log retention period in days."
  type        = number
  default     = 365
}

variable "kms_key_arn" {
  description = "KMS key ARN for log encryption. If null, a key is created."
  type        = string
  default     = null
}

variable "sns_topic_arn" {
  description = "SNS topic ARN for alarm notifications."
  type        = string
  default     = null
}

variable "error_rate_threshold" {
  description = "Error rate percentage threshold for the alarm."
  type        = number
  default     = 5
}

variable "latency_threshold_ms" {
  description = "P99 latency threshold in milliseconds."
  type        = number
  default     = 30000
}

variable "tags" {
  type    = map(string)
  default = {}
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.bedrock.name
}

output "log_group_arn" {
  value = aws_cloudwatch_log_group.bedrock.arn
}

output "kms_key_arn" {
  value = local.kms_key_arn
}

output "logging_role_arn" {
  value = aws_iam_role.bedrock_logging.arn
}
