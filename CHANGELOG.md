# Changelog

All notable changes are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [1.0.0] — 2026-07

### Added
- networking sub-module: VPC endpoints for Bedrock Runtime and Agent Runtime with restrictive security group
- guardrails sub-module: Bedrock Guardrail with harm content filters, PII detection/masking, topic denials, word blocking; pinned version resource
- knowledge-base sub-module: OpenSearch Serverless collection (VPC-only, encrypted) + Bedrock Knowledge Base + S3 data source with fixed-size chunking
- monitoring sub-module: KMS-encrypted CloudWatch Logs (365-day retention) + per-model error rate, P99 latency, and throttling alarms
- ISO 42001 control mapping in docs/iso-42001-control-mapping.md: every resource mapped to §clause, NIST AI RMF subcategory, and EU AI Act article
- Tag-based audit query for cross-account in-scope resource inventory
- private-rag-endpoint example

[Unreleased]: https://github.com/kentaz/terraform-aws-bedrock-governance/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/kentaz/terraform-aws-bedrock-governance/releases/tag/v1.0.0
