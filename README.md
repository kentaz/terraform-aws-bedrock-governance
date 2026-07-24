# terraform-aws-bedrock-governance

> Private, governed Amazon Bedrock deployment with Guardrails, VPC endpoints, invocation logging, and CloudWatch monitoring. Every resource annotated to the ISO/IEC 42001:2023 control it satisfies.

[![License](https://img.shields.io/badge/license-Apache_2.0-blue)](LICENSE)
[![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.5.0-623CE4?logo=terraform)](https://www.terraform.io/)
[![AWS Provider](https://img.shields.io/badge/aws_provider-%3E%3D5.31-FF9900?logo=amazonaws)](https://registry.terraform.io/providers/hashicorp/aws/latest)
[![Frameworks](https://img.shields.io/badge/governance-ISO_42001_·_NIST_AI_RMF_·_EU_AI_Act-0F4C81)](docs/iso-42001-control-mapping.md)

Most Bedrock deployments are a `boto3` call and a hardcoded model ID.
This module treats the Bedrock deployment as an AI system under governance
— with documented controls, access restrictions, content policy enforcement,
and continuous monitoring — rather than a one-off API integration.

The module bridges two worlds: **AWS infrastructure** and **AI governance
frameworks**. Every Terraform resource is tagged with the ISO 42001 clause
it satisfies. The [`docs/iso-42001-control-mapping.md`](docs/iso-42001-control-mapping.md)
document maps the full deployment to an ISO 42001 audit evidence trail.

---

## Architecture

```
module "bedrock_governance"
│
├── modules/networking       VPC endpoints for Bedrock Runtime + Agent Runtime
│                           Security group restricting access to permitted CIDRs
│                           → ISO 42001: §8.4 network isolation
│                             NIST AI RMF: MANAGE 2.2
│
├── modules/guardrails       Bedrock Guardrail with:
│                             - Content harm filters (sexual, violence, hate,
│                               misconduct, prompt injection)
│                             - PII detection + ANONYMIZE/BLOCK per entity type
│                             - Configurable denied topics
│                             - Managed profanity list + custom word blocks
│                             - Pinned production version
│                           → ISO 42001: §5.2 AI policy, Annex A §A.6.1
│                             NIST AI RMF: GOVERN 1.5, MANAGE 2.4
│                             EU AI Act: Art. 9(2)(b)
│
├── modules/knowledge-base   Bedrock Knowledge Base with:
│   (optional)                - OpenSearch Serverless vector collection
│                             - Network policy: AllowFromPublic = false
│                             - Data access policy: KB role only
│                             - S3 data source with documented prefix
│                             - Fixed-size chunking (512 tokens, 20% overlap)
│                           → ISO 42001: §8.4 data governance
│                             NIST AI RMF: MAP 3.5
│                             EU AI Act: Art. 10
│
└── modules/monitoring       CloudWatch Logs (KMS-encrypted, 365-day retention)
                             Per-model CloudWatch alarms:
                               - Invocation error rate
                               - P99 latency
                               - Throttling
                             IAM role for Bedrock invocation logging
                           → ISO 42001: §9.1 monitoring and measurement
                             NIST AI RMF: MEASURE 2.5–2.8
                             EU AI Act: Art. 12 (record-keeping)
```

---

## Quick start

```hcl
module "bedrock_governance" {
  source = "github.com/kentaz/terraform-aws-bedrock-governance"

  # Network isolation
  enable_vpc_endpoint = true
  vpc_id              = "vpc-0abc123"
  private_subnet_ids  = ["subnet-0abc", "subnet-0def"]
  allowed_cidr_blocks = ["10.0.0.0/8"]

  # Content policy + PII protection
  enable_guardrails = true

  # Monitoring
  monitored_model_ids = ["anthropic.claude-3-sonnet-20240229-v1:0"]
  alert_sns_topic_arn = "arn:aws:sns:eu-west-2:111111111111:ai-alerts"

  tags = {
    Environment   = "production"
    ISO42001Scope = "in-scope"
  }
}
```

```bash
terraform init
terraform plan
terraform apply
```

---

## What gets deployed

### Networking (optional, default: on)
- Security group for Bedrock endpoints (HTTPS from permitted CIDRs only)
- Interface VPC endpoint for `bedrock-runtime` with private DNS
- Interface VPC endpoint for `bedrock-agent-runtime` with private DNS

### Guardrails (optional, default: on)
- Bedrock Guardrail with harm category filters, PII detection, topic
  denials, and word blocking
- Pinned guardrail version resource for production stability
- Default content policy blocks at HIGH strength for sexual, violence,
  hate, and misconduct; blocks prompt injection at HIGH; moderate for insults
- Default PII policy anonymises email, phone, name, IP address; blocks
  credit card numbers, AWS keys, and passwords

### Knowledge Base (optional, default: off)
- OpenSearch Serverless collection for vector storage (network policy:
  VPC only, `AllowFromPublic = false`)
- Encryption, network, and data access policies
- Bedrock Knowledge Base pointing at the collection
- S3 data source with configurable prefix
- Fixed-size chunking (512 tokens, 20% overlap)

### Monitoring (always on)
- KMS key for log encryption (auto-created if no key ARN supplied)
- CloudWatch Logs group `/aws/bedrock/invocations` (365-day retention)
- IAM role for Bedrock invocation log delivery
- Per-model CloudWatch alarms: error rate, P99 latency, throttling

---

## ISO 42001 governance integration

See [`docs/iso-42001-control-mapping.md`](docs/iso-42001-control-mapping.md)
for the full mapping of every Terraform resource to its ISO 42001 clause,
NIST AI RMF subcategory, and EU AI Act article.

The document includes:
- A complete control mapping table
- A list of controls that require evidence beyond infrastructure
- An AWS CLI command to query all in-scope resources by tag

This module is designed to be used alongside the
[ai-governance-toolkit](https://github.com/kentaz/ai-governance-toolkit)
— the infrastructure controls here satisfy the technical implementation
requirements; the governance toolkit provides the policy, assessment, and
audit documents needed for full ISO 42001 conformity.

---

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `enable_vpc_endpoint` | Create Bedrock VPC endpoints | `bool` | `true` | no |
| `vpc_id` | VPC ID for the endpoints | `string` | `null` | if vpc_endpoint |
| `private_subnet_ids` | Subnet IDs for the endpoints | `list(string)` | `[]` | if vpc_endpoint |
| `allowed_cidr_blocks` | CIDRs allowed to use the endpoints | `list(string)` | `[]` | if vpc_endpoint |
| `enable_guardrails` | Create a Bedrock Guardrail | `bool` | `true` | no |
| `guardrail_name` | Name for the Guardrail | `string` | `bedrock-governance-guardrail` | no |
| `enable_knowledge_base` | Create a Bedrock Knowledge Base | `bool` | `false` | no |
| `knowledge_base_s3_bucket_arn` | S3 bucket ARN for KB documents | `string` | `null` | if knowledge_base |
| `monitored_model_ids` | Model IDs to create alarms for | `list(string)` | `[...]` | no |
| `alert_sns_topic_arn` | SNS topic for alarm notifications | `string` | `null` | no |
| `kms_key_arn` | KMS key for logs. If null, key is created | `string` | `null` | no |
| `tags` | Additional resource tags | `map(string)` | `{}` | no |

See [`variables.tf`](variables.tf) for the full list.

## Outputs

| Name | Description |
|------|-------------|
| `guardrail_id` | Bedrock Guardrail ID |
| `guardrail_arn` | Bedrock Guardrail ARN |
| `guardrail_version` | Pinned production version |
| `bedrock_log_group_name` | CloudWatch Logs group name |
| `bedrock_logging_role_arn` | IAM role ARN for invocation logging |
| `kms_key_arn` | KMS key ARN for log encryption |
| `knowledge_base_id` | Knowledge Base ID (if enabled) |
| `endpoint_security_group_id` | VPC endpoint security group ID |
| `governance_summary` | Map of which controls are active |

---

## Pre-commit and linting

```bash
pip install pre-commit
pre-commit install
pre-commit run --all-files

terraform fmt -recursive
terraform validate
tflint --recursive
```

---

## Roadmap

- **v1.1** — Bedrock Agent with configurable action groups and Lambda executor
- **v1.2** — Custom metric filter for guardrail intervention rate (alarms when
  content policy triggers exceed baseline — signals adversarial probing)
- **v1.3** — Cross-account Knowledge Base sharing via resource policies
- **v2.0** — Model evaluation job module with automated bias and accuracy
  reporting mapped to ISO 42001 §9.1 measurement requirements

---

## Author

Kenneth Zendera — Cloud Engineer · AWS Solutions Architect Professional ·
AWS Security Specialty · ISO/IEC 42001:2023 Lead Auditor · ISO/IEC 27001:2022 Lead Auditor

- GitHub: [@kentaz](https://github.com/kentaz)
- Site: [kenneth.zendera.co.za](https://kenneth.zendera.co.za)
- AI Governance Toolkit: [github.com/kentaz/ai-governance-toolkit](https://github.com/kentaz/ai-governance-toolkit)

## License

Apache License 2.0 — see [LICENSE](LICENSE).
