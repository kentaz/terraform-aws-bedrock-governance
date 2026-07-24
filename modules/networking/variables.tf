variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "allowed_cidr_blocks" {
  type    = list(string)
  default = []
}

variable "tags" {
  type    = map(string)
  default = {}
}

output "bedrock_runtime_endpoint_id" {
  value = aws_vpc_endpoint.bedrock_runtime.id
}

output "bedrock_agent_runtime_endpoint_id" {
  value = aws_vpc_endpoint.bedrock_agent_runtime.id
}

output "endpoint_security_group_id" {
  value = aws_security_group.bedrock_endpoint.id
}
