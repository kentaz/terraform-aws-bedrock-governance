terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.31.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ---------------------------------------------------------------------------
# Example: private Bedrock deployment with guardrails, VPC endpoint,
# invocation logging, and CloudWatch alarms.
#
# ISO 42001 compliance annotations:
#   - VPC endpoint:   §8.4 network isolation control
#   - Guardrails:     §5.2 AI policy technical enforcement
#   - Logging:        §9.1 monitoring and measurement
#   - Alarms:         §9.1 performance threshold monitoring
# ---------------------------------------------------------------------------

module "bedrock_governance" {
  source = "../../"

  # Network isolation — all inference traffic stays in the VPC
  enable_vpc_endpoint = true
  vpc_id              = var.vpc_id
  private_subnet_ids  = var.private_subnet_ids
  allowed_cidr_blocks = var.allowed_cidr_blocks

  # Guardrails — content policy + PII protection
  enable_guardrails             = true
  guardrail_name                = "production-guardrail"
  guardrail_blocked_input_messaging  = "This request is not permitted by the AI usage policy."
  guardrail_blocked_outputs_messaging = "This response is not permitted by the AI usage policy."

  # Add a denied topic specific to your use case
  guardrail_topic_policy_config = [
    {
      topics_config = [
        {
          name       = "legal-advice"
          definition = "Requests for specific legal advice, interpretation of laws, or representation"
          examples   = ["Am I liable for this?", "Is this contract valid?"]
          type       = "DENY"
        }
      ]
    }
  ]

  # Knowledge Base — disabled in this example; set to true with a real S3 bucket
  enable_knowledge_base = false

  # Monitoring — invocation logging + alarms on all target models
  monitored_model_ids        = ["anthropic.claude-3-sonnet-20240229-v1:0", "amazon.titan-text-express-v1"]
  bedrock_log_group_name     = "/aws/bedrock/production/invocations"
  bedrock_log_retention_days = 365
  alert_sns_topic_arn        = var.alert_sns_topic_arn

  tags = {
    Environment    = "production"
    Owner          = "ai-platform-team"
    ISO42001Scope  = "in-scope"
    CostCentre     = "ai-platform"
  }
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------
output "governance_summary"      { value = module.bedrock_governance.governance_summary }
output "guardrail_id"            { value = module.bedrock_governance.guardrail_id }
output "guardrail_version"       { value = module.bedrock_governance.guardrail_version }
output "bedrock_log_group_name"  { value = module.bedrock_governance.bedrock_log_group_name }
output "endpoint_sg_id"          { value = module.bedrock_governance.endpoint_security_group_id }

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
