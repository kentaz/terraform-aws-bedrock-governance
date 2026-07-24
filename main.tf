terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.31.0" # Bedrock resources GA'd in 5.31
    }
  }
}

# ---------------------------------------------------------------------------
# ISO 42001 §8.1 (Operational planning and control)
# All Bedrock traffic confined to the VPC — no internet egress path.
# Satisfies ISO 42001 §8.4 (AI system lifecycle) network isolation control.
# ---------------------------------------------------------------------------
module "networking" {
  count  = var.enable_vpc_endpoint ? 1 : 0
  source = "./modules/networking"

  vpc_id              = var.vpc_id
  subnet_ids          = var.private_subnet_ids
  allowed_cidr_blocks = var.allowed_cidr_blocks
  tags                = local.merged_tags
}

# ---------------------------------------------------------------------------
# ISO 42001 Annex A — A.6.1 (Policies for AI system operation)
# Guardrails enforce content policy, PII blocking, topic restrictions,
# and grounding checks. Every constraint here is a documented AI policy
# control satisfying ISO 42001 §5.2 and NIST AI RMF GOVERN 1.5.
# ---------------------------------------------------------------------------
module "guardrails" {
  count  = var.enable_guardrails ? 1 : 0
  source = "./modules/guardrails"

  guardrail_name                      = var.guardrail_name
  guardrail_description               = var.guardrail_description
  blocked_input_messaging             = var.guardrail_blocked_input_messaging
  blocked_outputs_messaging           = var.guardrail_blocked_outputs_messaging
  content_policy_config               = var.guardrail_content_policy_config
  sensitive_information_policy_config = var.guardrail_sensitive_information_policy_config
  topic_policy_config                 = var.guardrail_topic_policy_config
  word_policy_config                  = var.guardrail_word_policy_config
  tags                                = local.merged_tags
}

# ---------------------------------------------------------------------------
# ISO 42001 §8.4 (AI system lifecycle — data governance)
# Knowledge Base uses a VPC-endpointed OpenSearch Serverless collection.
# Documents are chunked, embedded, and stored; the data pipeline is
# documented for ISO 42001 §8.4 data provenance requirements.
# ---------------------------------------------------------------------------
module "knowledge_base" {
  count  = var.enable_knowledge_base ? 1 : 0
  source = "./modules/knowledge-base"

  knowledge_base_name        = var.knowledge_base_name
  knowledge_base_description = var.knowledge_base_description
  foundation_model_arn       = var.embedding_model_arn
  s3_data_source_bucket_arn  = var.knowledge_base_s3_bucket_arn
  s3_data_source_prefix      = var.knowledge_base_s3_prefix
  tags                       = local.merged_tags
}

# ---------------------------------------------------------------------------
# ISO 42001 §9.1 (Monitoring, measurement, analysis and evaluation)
# NIST AI RMF MEASURE 2.5–2.8 (AI system performance monitoring)
# CloudWatch alarms on model invocation errors, latency, and throttling.
# Invocation logs sent to CloudWatch Logs for audit and anomaly detection.
# ---------------------------------------------------------------------------
module "monitoring" {
  source = "./modules/monitoring"

  model_ids               = var.monitored_model_ids
  log_group_name          = var.bedrock_log_group_name
  log_retention_days      = var.bedrock_log_retention_days
  kms_key_arn             = var.kms_key_arn
  sns_topic_arn           = var.alert_sns_topic_arn
  error_rate_threshold    = var.alarm_error_rate_threshold
  latency_threshold_ms    = var.alarm_latency_threshold_ms
  tags                    = local.merged_tags
}

# ---------------------------------------------------------------------------
# Locals
# ---------------------------------------------------------------------------
locals {
  merged_tags = merge(
    {
      ManagedBy     = "terraform-aws-bedrock-governance"
      ISO42001Scope = "in-scope"
      AISystem      = "bedrock"
    },
    var.tags
  )
}
