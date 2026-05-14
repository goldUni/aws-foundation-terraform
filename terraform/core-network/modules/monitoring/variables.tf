variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "enable_cloudwatch_dashboard" {
  description = "Create CloudWatch dashboard for network metrics"
  type        = bool
  default     = true
}

variable "enable_aws_config" {
  description = "Enable AWS Config for network compliance"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}