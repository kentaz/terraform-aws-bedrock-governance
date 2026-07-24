data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# ---------------------------------------------------------------------------
# IAM role for Knowledge Base
# ISO 42001 §8.4 (AI lifecycle — data access controls)
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "kb_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["bedrock.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_iam_role" "knowledge_base" {
  name               = "bedrock-knowledge-base-${var.knowledge_base_name}"
  assume_role_policy = data.aws_iam_policy_document.kb_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "kb_s3" {
  statement {
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:ListBucket"]
    resources = [
      var.s3_data_source_bucket_arn,
      "${var.s3_data_source_bucket_arn}/*",
    ]
  }

  statement {
    effect    = "Allow"
    actions   = ["bedrock:InvokeModel"]
    resources = [var.foundation_model_arn]
  }
}

resource "aws_iam_role_policy" "kb_s3" {
  name   = "knowledge-base-s3-bedrock"
  role   = aws_iam_role.knowledge_base.id
  policy = data.aws_iam_policy_document.kb_s3.json
}

# ---------------------------------------------------------------------------
# OpenSearch Serverless — vector collection for embeddings
# ---------------------------------------------------------------------------
resource "aws_opensearchserverless_security_policy" "encryption" {
  name        = "${var.knowledge_base_name}-enc"
  type        = "encryption"
  description = "Encryption policy for Knowledge Base vector collection"
  policy = jsonencode({
    Rules = [
      {
        ResourceType = "collection"
        Resource     = ["collection/${var.knowledge_base_name}-vectors"]
      }
    ]
    AWSOwnedKey = true
  })
}

resource "aws_opensearchserverless_security_policy" "network" {
  name        = "${var.knowledge_base_name}-net"
  type        = "network"
  description = "Network policy — VPC-only access for Knowledge Base vector collection"
  policy = jsonencode([
    {
      Rules = [
        {
          ResourceType = "collection"
          Resource     = ["collection/${var.knowledge_base_name}-vectors"]
        },
        {
          ResourceType = "dashboard"
          Resource     = ["collection/${var.knowledge_base_name}-vectors"]
        }
      ]
      AllowFromPublic = false
    }
  ])
}

resource "aws_opensearchserverless_access_policy" "data" {
  name        = "${var.knowledge_base_name}-data"
  type        = "data"
  description = "Data access policy — Bedrock Knowledge Base role only"
  policy = jsonencode([
    {
      Rules = [
        {
          ResourceType = "index"
          Resource     = ["index/${var.knowledge_base_name}-vectors/*"]
          Permission   = [
            "aoss:CreateIndex",
            "aoss:DeleteIndex",
            "aoss:UpdateIndex",
            "aoss:DescribeIndex",
            "aoss:ReadDocument",
            "aoss:WriteDocument",
          ]
        },
        {
          ResourceType = "collection"
          Resource     = ["collection/${var.knowledge_base_name}-vectors"]
          Permission   = ["aoss:CreateCollectionItems"]
        }
      ]
      Principal = [aws_iam_role.knowledge_base.arn]
    }
  ])
}

resource "aws_opensearchserverless_collection" "vectors" {
  name        = "${var.knowledge_base_name}-vectors"
  type        = "VECTORSEARCH"
  description = "Vector store for Bedrock Knowledge Base — ${var.knowledge_base_description}"

  tags = merge(var.tags, {
    ISO42001Control = "§8.4-data-governance"
  })

  depends_on = [
    aws_opensearchserverless_security_policy.encryption,
    aws_opensearchserverless_security_policy.network,
    aws_opensearchserverless_access_policy.data,
  ]
}

# ---------------------------------------------------------------------------
# Bedrock Knowledge Base
# ISO 42001 §8.4 (AI system lifecycle — data sources must be documented)
# The S3 data source prefix and bucket are documented in Terraform state
# and in the AI System Inventory, satisfying the provenance requirement.
# ---------------------------------------------------------------------------
resource "aws_bedrockagent_knowledge_base" "this" {
  name        = var.knowledge_base_name
  description = var.knowledge_base_description
  role_arn    = aws_iam_role.knowledge_base.arn

  knowledge_base_configuration {
    type = "VECTOR"
    vector_knowledge_base_configuration {
      embedding_model_arn = var.foundation_model_arn
    }
  }

  storage_configuration {
    type = "OPENSEARCH_SERVERLESS"
    opensearch_serverless_configuration {
      collection_arn    = aws_opensearchserverless_collection.vectors.arn
      vector_index_name = "bedrock-knowledge-base-index"
      field_mapping {
        vector_field   = "bedrock-knowledge-base-default-vector"
        text_field     = "AMAZON_BEDROCK_TEXT_CHUNK"
        metadata_field = "AMAZON_BEDROCK_METADATA"
      }
    }
  }

  tags = merge(var.tags, {
    ISO42001Control = "§8.4-data-governance §8.4-data-provenance"
    NISTAIRMFRef    = "MAP-3.5"
  })

  depends_on = [aws_iam_role_policy.kb_s3]
}

# S3 data source
resource "aws_bedrockagent_data_source" "s3" {
  knowledge_base_id = aws_bedrockagent_knowledge_base.this.id
  name              = "${var.knowledge_base_name}-s3-source"
  description       = "S3 data source for Knowledge Base. Bucket: ${var.s3_data_source_bucket_arn}"

  data_source_configuration {
    type = "S3"
    s3_configuration {
      bucket_arn         = var.s3_data_source_bucket_arn
      inclusion_prefixes = var.s3_data_source_prefix != "" ? [var.s3_data_source_prefix] : null
    }
  }

  vector_ingestion_configuration {
    chunking_configuration {
      chunking_strategy = "FIXED_SIZE"
      fixed_size_chunking_configuration {
        max_tokens         = 512
        overlap_percentage = 20
      }
    }
  }
}
