variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
}

variable "public_subnet_ids" {
  description = "IDs of public subnets"
  type        = list(string)
}

variable "private_app_subnet_ids" {
  description = "IDs of private app subnets"
  type        = list(string)
}

variable "private_db_subnet_ids" {
  description = "IDs of private database subnets"
  type        = list(string)
}

variable "private_cache_subnet_ids" {
  description = "IDs of private cache subnets"
  type        = list(string)
}

variable "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  type        = string
}

variable "nat_gateway_ids" {
  description = "IDs of the NAT Gateways"
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway for all private subnets"
  type        = bool
  default     = false
}

variable "enable_ipv6" {
  description = "Enable IPv6 support"
  type        = bool
  default     = true
}

variable "create_isolated_route_tables" {
  description = "Create isolated route tables for database/cache subnets (no internet access)"
  type        = bool
  default     = false
}

variable "s3_endpoint_id" {
  description = "ID of S3 VPC Endpoint (if created)"
  type        = string
  default     = ""
}

variable "dynamodb_endpoint_id" {
  description = "ID of DynamoDB VPC Endpoint (if created)"
  type        = string
  default     = ""
}

variable "s3_cidr_blocks" {
  description = "CIDR blocks for S3 service"
  type        = list(string)
  default     = ["52.92.0.0/15"] # AWS S3 CIDR range
}

variable "dynamodb_cidr_blocks" {
  description = "CIDR blocks for DynamoDB service"
  type        = list(string)
  default     = ["52.94.0.0/15"] # AWS DynamoDB CIDR range
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}