variable "aws_region" {
  description = "AWS region."
  type        = string
  default     = "eu-west-2"
}

variable "vpc_id" {
  description = "VPC ID for Bedrock endpoints."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for Bedrock endpoints."
  type        = list(string)
}

variable "allowed_cidr_blocks" {
  description = "CIDRs permitted to use Bedrock endpoints."
  type        = list(string)
}

variable "alert_sns_topic_arn" {
  description = "SNS topic ARN for CloudWatch alarm notifications."
  type        = string
  default     = null
}
