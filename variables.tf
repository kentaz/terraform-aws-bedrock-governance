# ---------------------------------------------------------------------------
# Feature flags
# ---------------------------------------------------------------------------

variable "enable_vpc_endpoint" {
  description = "Create a VPC endpoint for Bedrock Runtime, confining all inference traffic to the VPC. Requires vpc_id and private_subnet_ids."
  type        = bool
  default     = true
}

variable "enable_guardrails" {
  description = "Create a Bedrock Guardrail enforcing the configured content, PII, and topic policies."
  type        = bool
  default     = true
}

variable "enable_knowledge_base" {
  description = "Create a Bedrock Knowledge Base backed by an OpenSearch Serverless collection."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Networking
# ---------------------------------------------------------------------------

variable "vpc_id" {
  description = "ID of the VPC in which to create the Bedrock VPC endpoint."
  type        = string
  default     = null
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for the Bedrock VPC endpoint."
  type        = list(string)
  default     = []
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to use the Bedrock VPC endpoint."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Guardrails
# ISO 42001 §5.2 (AI policy), NIST AI RMF GOVERN 1.5
# ---------------------------------------------------------------------------

variable "guardrail_name" {
  description = "Name of the Bedrock Guardrail."
  type        = string
  default     = "bedrock-governance-guardrail"
}

variable "guardrail_description" {
  description = "Description of the Guardrail and its policy intent."
  type        = string
  default     = "Content, PII, and topic guardrail — managed by terraform-aws-bedrock-governance. ISO 42001 §5.2 policy control."
}

variable "guardrail_blocked_input_messaging" {
  description = "Message returned to the user when input is blocked by the Guardrail."
  type        = string
  default     = "Your request could not be processed because it contains content that is not permitted by our AI usage policy."
}

variable "guardrail_blocked_outputs_messaging" {
  description = "Message returned when model output is blocked by the Guardrail."
  type        = string
  default     = "The response could not be provided because it contains content that is not permitted by our AI usage policy."
}

variable "guardrail_content_policy_config" {
  description = "Content filter configuration. Each entry specifies a harm category and the input/output filter strength."
  type = list(object({
    filters_config = list(object({
      type             = string
      input_strength   = string
      output_strength  = string
    }))
  }))
  default = [
    {
      filters_config = [
        { type = "SEXUAL",    input_strength = "HIGH",   output_strength = "HIGH" },
        { type = "VIOLENCE",  input_strength = "HIGH",   output_strength = "HIGH" },
        { type = "HATE",      input_strength = "HIGH",   output_strength = "HIGH" },
        { type = "INSULTS",   input_strength = "MEDIUM", output_strength = "MEDIUM" },
        { type = "MISCONDUCT",input_strength = "HIGH",   output_strength = "HIGH" },
        { type = "PROMPT_ATTACK", input_strength = "HIGH", output_strength = "NONE" },
      ]
    }
  ]
}

variable "guardrail_sensitive_information_policy_config" {
  description = "PII entity detection and masking configuration. ISO 42001 §8.4 data governance control."
  type = list(object({
    pii_entities_config = optional(list(object({
      type   = string
      action = string
    })), [])
    regexes_config = optional(list(object({
      name        = string
      description = string
      pattern     = string
      action      = string
    })), [])
  }))
  default = [
    {
      pii_entities_config = [
        { type = "EMAIL",             action = "ANONYMIZE" },
        { type = "PHONE",             action = "ANONYMIZE" },
        { type = "NAME",              action = "ANONYMIZE" },
        { type = "CREDIT_DEBIT_CARD_NUMBER", action = "BLOCK" },
        { type = "AWS_ACCESS_KEY",    action = "BLOCK" },
        { type = "AWS_SECRET_KEY",    action = "BLOCK" },
        { type = "PASSWORD",          action = "BLOCK" },
        { type = "IP_ADDRESS",        action = "ANONYMIZE" },
      ]
    }
  ]
}

variable "guardrail_topic_policy_config" {
  description = "Denied topic configuration. Define topics the model must not engage with."
  type = list(object({
    topics_config = list(object({
      name       = string
      definition = string
      examples   = optional(list(string), [])
      type       = string
    }))
  }))
  default = []
}

variable "guardrail_word_policy_config" {
  description = "Blocked word configuration."
  type = list(object({
    words_config                = optional(list(object({ text = string })), [])
    managed_word_lists_config   = optional(list(object({ type = string })), [{ type = "PROFANITY" }])
  }))
  default = [{ managed_word_lists_config = [{ type = "PROFANITY" }] }]
}

# ---------------------------------------------------------------------------
# Knowledge Base
# ISO 42001 §8.4 (data governance throughout lifecycle)
# ---------------------------------------------------------------------------

variable "knowledge_base_name" {
  description = "Name for the Bedrock Knowledge Base."
  type        = string
  default     = "bedrock-knowledge-base"
}

variable "knowledge_base_description" {
  description = "Description of the Knowledge Base and its data sources."
  type        = string
  default     = "Bedrock Knowledge Base — managed by terraform-aws-bedrock-governance."
}

variable "embedding_model_arn" {
  description = "ARN of the Bedrock foundation model to use for document embedding."
  type        = string
  default     = "arn:aws:bedrock:eu-west-2::foundation-model/amazon.titan-embed-text-v1"
}

variable "knowledge_base_s3_bucket_arn" {
  description = "ARN of the S3 bucket containing Knowledge Base source documents."
  type        = string
  default     = null
}

variable "knowledge_base_s3_prefix" {
  description = "S3 key prefix to scope which documents are ingested."
  type        = string
  default     = "knowledge-base/"
}

# ---------------------------------------------------------------------------
# Monitoring
# ISO 42001 §9.1, NIST AI RMF MEASURE 2.5–2.8
# ---------------------------------------------------------------------------

variable "monitored_model_ids" {
  description = "List of Bedrock model IDs to create CloudWatch alarms for."
  type        = list(string)
  default     = ["amazon.titan-text-express-v1", "anthropic.claude-3-sonnet-20240229-v1:0"]
}

variable "bedrock_log_group_name" {
  description = "CloudWatch Logs group name for Bedrock invocation logging."
  type        = string
  default     = "/aws/bedrock/invocations"
}

variable "bedrock_log_retention_days" {
  description = "Retention period in days for Bedrock invocation logs."
  type        = number
  default     = 365
}

variable "kms_key_arn" {
  description = "KMS key ARN for encrypting CloudWatch Logs. If null, a key is created."
  type        = string
  default     = null
}

variable "alarm_error_rate_threshold" {
  description = "Percentage of invocation errors that triggers the error-rate alarm."
  type        = number
  default     = 5
}

variable "alarm_latency_threshold_ms" {
  description = "P99 latency in milliseconds that triggers the latency alarm."
  type        = number
  default     = 30000
}

# ---------------------------------------------------------------------------
# Shared
# ---------------------------------------------------------------------------

variable "alert_sns_topic_arn" {
  description = "SNS topic ARN for CloudWatch alarm notifications."
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags applied to all resources. ISO 42001 §8.4: tags enable AI system inventory traceability."
  type        = map(string)
  default     = {}
}
