# ISO/IEC 42001:2023 Control Mapping

**Version:** 1.0
**Last updated:** 2026-07
**Purpose:** Maps every Terraform resource in this module to the
ISO/IEC 42001:2023 clause or Annex A control it satisfies. Use this
document as evidence during an ISO 42001 internal audit or
pre-certification gap assessment.

Also cross-references NIST AI RMF subcategories and EU AI Act articles
where applicable.

---

## How to use this document

During an ISO 42001 audit of a Bedrock deployment:

1. Retrieve the Terraform state for this module: `terraform show`
2. Cross-reference each resource against the control column below
3. The resource existence (in state) plus its configuration (in code)
   constitutes documented evidence of the control implementation
4. For controls requiring additional evidence beyond infrastructure
   (e.g. staff training, policy sign-off), refer to the
   [AI Governance Toolkit](https://github.com/kentaz/ai-governance-toolkit)

---

## Control mapping table

| Terraform resource | ISO 42001 clause / control | NIST AI RMF | EU AI Act | Evidence produced |
|-------------------|---------------------------|-------------|-----------|------------------|
| `aws_security_group.bedrock_endpoint` | §8.4 AI system lifecycle — network security | MANAGE 2.2 | Art. 9(2)(d) | SG rules restricting Bedrock endpoint to permitted CIDRs only |
| `aws_vpc_endpoint.bedrock_runtime` | §8.4 AI system lifecycle — network isolation | MANAGE 2.2 | Art. 15(3) | Private DNS endpoint; no public route to Bedrock API |
| `aws_vpc_endpoint.bedrock_agent_runtime` | §8.4 AI system lifecycle — network isolation | MANAGE 2.2 | Art. 15(3) | Private DNS endpoint for Knowledge Base agent queries |
| `aws_bedrock_guardrail.this` | §5.2 AI policy technical enforcement | GOVERN 1.5, MANAGE 2.4 | Art. 9(2)(b) | Content, PII, and topic filter configuration documented in code |
| `aws_bedrock_guardrail.this` (content_policy_config) | Annex A §A.6.1 Policies for AI system operation | GOVERN 1.5 | Art. 9(2)(b) | Harm category filters (sexual, violence, hate, misconduct, prompt attack) with documented strengths |
| `aws_bedrock_guardrail.this` (sensitive_information_policy_config) | §8.4 Data governance — PII minimisation | MAP 3.5, MANAGE 2.4 | Art. 10(5), GDPR Art. 25 | PII entity detection with ANONYMIZE/BLOCK actions per entity type |
| `aws_bedrock_guardrail.this` (topic_policy_config) | §5.2 AI policy — permitted use scope | GOVERN 1.5 | Art. 9(2)(b) | Denied topics defined with definitions and examples |
| `aws_bedrock_guardrail_version.this` | §7.5 Documented information — version control | GOVERN 1.3 | Art. 11(1) | Pinned guardrail version; production always references an immutable version |
| `aws_kms_key.bedrock_logs` | §8.4 Data confidentiality — log encryption | MAP 3.5 | Art. 12(1) | KMS key with rotation enabled; 30-day deletion window |
| `aws_kms_alias.bedrock_logs` | §7.5 Documented information — identifiability | GOVERN 1.3 | — | Human-readable alias improves auditability of key usage |
| `aws_cloudwatch_log_group.bedrock` | §9.1 Monitoring — invocation logging | MEASURE 2.6 | Art. 12(1)(a) | 365-day retention; KMS-encrypted; captures all model invocations |
| `aws_iam_role.bedrock_logging` | §8.4 Lifecycle — least privilege | MAP 3.5 | Art. 9(2)(d) | Dedicated role with minimum permissions for log delivery only |
| `aws_cloudwatch_metric_alarm.model_error_rate` | §9.1 Performance evaluation thresholds | MEASURE 2.5 | Art. 9(7) | Error rate alarm fires when invocation failures exceed configured threshold |
| `aws_cloudwatch_metric_alarm.model_latency` | §9.1 Performance evaluation — latency | MEASURE 2.8 | Art. 9(7) | P99 latency alarm; signals degraded model responsiveness |
| `aws_cloudwatch_metric_alarm.model_throttles` | §9.1 Availability monitoring | MEASURE 2.5 | Art. 9(7) | Throttling alarm; surfaces quota exhaustion before it impacts users |
| `aws_opensearchserverless_security_policy.encryption` (encryption) | §8.4 Data governance — vector store encryption | MAP 3.5 | Art. 10(5) | AWS-owned KMS encryption for OpenSearch Serverless collection |
| `aws_opensearchserverless_security_policy.network` (network) | §8.4 Network isolation — vector store | MANAGE 2.2 | Art. 15(3) | `AllowFromPublic: false`; only VPC-connected principals can access |
| `aws_opensearchserverless_access_policy.data` | §8.4 Access control — vector store | MAP 3.5 | Art. 9(2)(d) | Only the KB IAM role can read/write the index; no public access |
| `aws_bedrockagent_knowledge_base.this` | §8.4 AI system lifecycle — data source documentation | MAP 3.5, GOVERN 1.3 | Art. 10(1)(c) | Data source bucket ARN and prefix documented in Terraform state |
| `aws_bedrockagent_data_source.s3` (chunking_configuration) | §8.4 Data governance — preprocessing | MAP 3.5 | Art. 10(2) | Fixed-size chunking with 20% overlap; parameters version-controlled |
| All resources (tags: `ISO42001Scope = "in-scope"`) | §8.4 AI system inventory | MAP 1.1 | Art. 11 | Tags enable cross-account inventory queries; maps to AI System Inventory |
| All resources (tags: `ISO42001Control`) | §7.5 Documented information — traceability | GOVERN 1.3 | Art. 11 | Per-resource control annotation; auditors can identify control intent from tag |

---

## Controls NOT satisfied by infrastructure alone

The following ISO 42001 controls require evidence beyond what Terraform
can produce. Reference the linked documents from the
[AI Governance Toolkit](https://github.com/kentaz/ai-governance-toolkit).

| ISO 42001 clause | What is required | Where to find evidence |
|-----------------|-----------------|----------------------|
| §4.1 Organisational context | Documentation of external/internal issues affecting the AIMS | AI Governance Policy (POL-AI-001) §4 |
| §5.1 Leadership commitment | Evidence of top management engagement | Management review minutes |
| §5.2 AI policy | Formal, approved AI governance policy | AI Governance Policy (POL-AI-001) |
| §6.1 Risk assessment | Risk register with treatment plans | AI Risk Register |
| §7.2 Competence | Training records for staff operating Bedrock | HR training records |
| §7.3 Awareness | Evidence of staff awareness programme | Training completion records |
| §8.2 AI risk assessment | Formal risk assessment for this AI system | AI System Impact Assessment |
| §8.3 AI system impact assessment | Impact assessment against §8.3 criteria | AI System Impact Assessment |
| §9.2 Internal audit | Evidence of completed internal audit | ISO 42001 Audit Checklist |
| §9.3 Management review | Management review minutes | Management review record |
| §10.1 Continual improvement | Evidence of improvement actions | Risk Register — action log |

---

## Tag-based audit query

To produce an inventory of all in-scope Bedrock governance resources
across an AWS account:

```bash
aws resourcegroupstaggingapi get-resources \
  --tag-filters Key=ISO42001Scope,Values=in-scope \
  --resource-type-filters \
    bedrock:guardrail \
    bedrock:knowledge-base \
    logs:log-group \
    ec2:vpc-endpoint \
    kms:key \
  --query 'ResourceTagMappingList[*].{ARN:ResourceARN,Tags:Tags}' \
  --output table
```

This output constitutes partial evidence for ISO 42001 §8.4 (AI system
inventory) when cross-referenced with the [AI System Inventory](https://github.com/kentaz/ai-governance-toolkit/blob/main/02-govern/ai-system-inventory.md).

---

## Revision history

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-07 | Kenneth Zendera | Initial release |
