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

variable "create_bastion_sg" {
  description = "Create a security group for bastion host"
  type        = bool
  default     = false
}

variable "bastion_allowed_cidrs" {
  description = "List of CIDR blocks allowed to SSH to bastion"
  type        = list(string)
  default     = []
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks of private app subnets for ALB egress rules"
  type        = list(string)
  default     = []
}

variable "allow_http_from_internet" {
  description = "Allow HTTP traffic from internet (consider HTTPS redirect instead)"
  type        = bool
  default     = true
}

variable "enable_cloudfront_access" {
  description = "Enable access from CloudFront IP ranges"
  type        = bool
  default     = false
}

variable "health_check_cidrs" {
  description = "CIDR blocks allowed for health checks"
  type        = list(string)
  default     = []
}

variable "health_check_port" {
  description = "Port for health checks"
  type        = number
  default     = 80
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "vpn_cidr_block" {
  description = "CIDR block for VPN clients"
  type        = string
  default     = ""
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC for internal access"
  type        = string
}

variable "additional_vpn_cidrs" {
  description = "Additional VPN CIDR blocks to allow access (for cross-VPC VPN access)"
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "List of security group IDs allowed to access the ALB (e.g., cloudflared tunnel)"
  type        = list(string)
  default     = []
}