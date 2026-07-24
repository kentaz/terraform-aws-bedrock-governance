variable "knowledge_base_name" {
  description = "Name for the Bedrock Knowledge Base and OpenSearch collection."
  type        = string
}

variable "knowledge_base_description" {
  description = "Description of the Knowledge Base and its data sources."
  type        = string
  default     = ""
}

variable "foundation_model_arn" {
  description = "ARN of the Bedrock embedding model."
  type        = string
}

variable "s3_data_source_bucket_arn" {
  description = "ARN of the S3 bucket containing source documents."
  type        = string
}

variable "s3_data_source_prefix" {
  description = "S3 key prefix to scope document ingestion."
  type        = string
  default     = ""
}

variable "tags" {
  type    = map(string)
  default = {}
}

output "knowledge_base_id"  { value = aws_bedrockagent_knowledge_base.this.id }
output "knowledge_base_arn" { value = aws_bedrockagent_knowledge_base.this.arn }
output "data_source_id"     { value = aws_bedrockagent_data_source.s3.data_source_id }
output "collection_arn"     { value = aws_opensearchserverless_collection.vectors.arn }
output "kb_role_arn"        { value = aws_iam_role.knowledge_base.arn }
