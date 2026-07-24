output "bedrock_runtime_endpoint_id" {
  description = "ID of the Bedrock Runtime VPC endpoint."
  value       = var.enable_vpc_endpoint ? module.networking[0].bedrock_runtime_endpoint_id : null
}

output "endpoint_security_group_id" {
  description = "Security group ID attached to the Bedrock VPC endpoints."
  value       = var.enable_vpc_endpoint ? module.networking[0].endpoint_security_group_id : null
}

output "guardrail_id" {
  description = "Bedrock Guardrail ID."
  value       = var.enable_guardrails ? module.guardrails[0].guardrail_id : null
}

output "guardrail_arn" {
  description = "Bedrock Guardrail ARN."
  value       = var.enable_guardrails ? module.guardrails[0].guardrail_arn : null
}

output "guardrail_version" {
  description = "Pinned Guardrail version for production use."
  value       = var.enable_guardrails ? module.guardrails[0].guardrail_version : null
}

output "knowledge_base_id" {
  description = "Bedrock Knowledge Base ID."
  value       = var.enable_knowledge_base ? module.knowledge_base[0].knowledge_base_id : null
}

output "knowledge_base_arn" {
  description = "Bedrock Knowledge Base ARN."
  value       = var.enable_knowledge_base ? module.knowledge_base[0].knowledge_base_arn : null
}

output "bedrock_log_group_name" {
  description = "CloudWatch Logs group receiving Bedrock invocation logs."
  value       = module.monitoring.log_group_name
}

output "bedrock_log_group_arn" {
  description = "ARN of the Bedrock invocation log group."
  value       = module.monitoring.log_group_arn
}

output "bedrock_logging_role_arn" {
  description = "IAM role ARN for Bedrock invocation logging."
  value       = module.monitoring.logging_role_arn
}

output "kms_key_arn" {
  description = "KMS key ARN used for log encryption."
  value       = module.monitoring.kms_key_arn
}

output "governance_summary" {
  description = "Summary of which governance controls are active."
  value = {
    vpc_endpoint   = var.enable_vpc_endpoint
    guardrails     = var.enable_guardrails
    knowledge_base = var.enable_knowledge_base
    invocation_logging = true
    cloudwatch_alarms  = var.alert_sns_topic_arn != null
  }
}
