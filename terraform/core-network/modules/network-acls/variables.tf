variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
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

variable "app_port" {
  description = "Port for application servers"
  type        = number
  default     = 8080
}

variable "db_ports" {
  description = "Ports for database servers (supports multiple database types)"
  type        = list(number)
  default     = [3306, 5432]
}

variable "cache_port" {
  description = "Port for cache servers"
  type        = number
  default     = 6379
}

variable "allow_icmp" {
  description = "Allow ICMP traffic for troubleshooting"
  type        = bool
  default     = false
}

variable "allow_ssh_to_public" {
  description = "Allow SSH access to public subnets (for bastion hosts)"
  type        = bool
  default     = false
}

variable "enable_bastion_access" {
  description = "Enable SSH access from bastion to private subnets"
  type        = bool
  default     = false
}

variable "allow_http_outbound" {
  description = "Allow HTTP outbound from private app subnets"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "vpn_cidr" {
  description = "CIDR block for VPN clients"
  type        = string
  default     = ""
}

variable "additional_vpn_cidrs" {
  description = "Additional VPN CIDR blocks to allow access (for cross-VPC VPN access)"
  type        = list(string)
  default     = []
}