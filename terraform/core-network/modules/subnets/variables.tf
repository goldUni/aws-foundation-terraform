variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "vpc_ipv6_cidr_block" {
  description = "IPv6 CIDR block of the VPC"
  type        = string
  default     = null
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

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private app subnets"
  type        = list(string)
}

variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private database subnets"
  type        = list(string)
}

variable "private_cache_subnet_cidrs" {
  description = "CIDR blocks for private cache subnets"
  type        = list(string)
}

variable "enable_ipv6" {
  description = "Enable IPv6 support"
  type        = bool
  default     = true
}

variable "eks_public_subnet_tags" {
  description = "Additional tags for public subnets for EKS"
  type        = map(string)
  default     = {}
}

variable "eks_private_subnet_tags" {
  description = "Additional tags for private subnets for EKS"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

