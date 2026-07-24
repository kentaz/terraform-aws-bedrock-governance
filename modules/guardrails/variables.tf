variable "guardrail_name" {
  description = "Name of the Bedrock Guardrail."
  type        = string
}

variable "guardrail_description" {
  description = "Description of the Guardrail."
  type        = string
  default     = ""
}

variable "blocked_input_messaging" {
  description = "Message returned when input is blocked."
  type        = string
}

variable "blocked_outputs_messaging" {
  description = "Message returned when output is blocked."
  type        = string
}

variable "content_policy_config" {
  description = "Content filter configuration."
  type        = any
  default     = []
}

variable "sensitive_information_policy_config" {
  description = "PII detection and masking configuration."
  type        = any
  default     = []
}

variable "topic_policy_config" {
  description = "Denied topic configuration."
  type        = any
  default     = []
}

variable "word_policy_config" {
  description = "Word blocking configuration."
  type        = any
  default     = []
}

variable "tags" {
  type    = map(string)
  default = {}
}

output "guardrail_id"      { value = aws_bedrock_guardrail.this.guardrail_id }
output "guardrail_arn"     { value = aws_bedrock_guardrail.this.guardrail_arn }
output "guardrail_version" { value = aws_bedrock_guardrail_version.this.version }
