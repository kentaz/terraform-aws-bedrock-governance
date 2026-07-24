# ---------------------------------------------------------------------------
# VPC endpoint for Bedrock Runtime
# ISO 42001 §8.4 (AI system lifecycle — network isolation)
# NIST AI RMF MANAGE 2.2 (mechanisms to sustain safe AI operation)
#
# All model inference traffic stays within the VPC — no public internet
# path to the Bedrock API. Eliminates the risk of inference traffic being
# intercepted in transit or inadvertently egressing to the internet.
# ---------------------------------------------------------------------------

resource "aws_security_group" "bedrock_endpoint" {
  name        = "bedrock-vpc-endpoint"
  description = "Security group for Bedrock Runtime VPC endpoint — allows HTTPS from permitted CIDRs only"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS from permitted CIDRs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  # No egress rules — VPC endpoints do not initiate outbound connections
  tags = merge(var.tags, {
    Name             = "bedrock-vpc-endpoint-sg"
    ISO42001Control  = "§8.4-network-isolation"
  })
}

# Bedrock Runtime endpoint (model inference)
resource "aws_vpc_endpoint" "bedrock_runtime" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.bedrock-runtime"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.bedrock_endpoint.id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name            = "bedrock-runtime-endpoint"
    ISO42001Control = "§8.4-network-isolation"
  })
}

# Bedrock Agent Runtime endpoint (for Knowledge Base queries)
resource "aws_vpc_endpoint" "bedrock_agent_runtime" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.bedrock-agent-runtime"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.bedrock_endpoint.id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name            = "bedrock-agent-runtime-endpoint"
    ISO42001Control = "§8.4-network-isolation"
  })
}

data "aws_region" "current" {}
