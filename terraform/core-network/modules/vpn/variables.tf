variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs to associate with VPN endpoint"
  type        = list(string)
}

variable "vpn_cidr_block" {
  description = "CIDR block for VPN clients (must not overlap with VPC CIDR)"
  type        = string
  default     = "10.100.0.0/22"
}

variable "split_tunnel" {
  description = "Enable split tunneling (route only VPC traffic through VPN)"
  type        = bool
  default     = true
}

variable "dns_servers" {
  description = "List of DNS servers for VPN clients"
  type        = list(string)
  default     = []
}

variable "enable_internet_access" {
  description = "Allow VPN clients to access the internet through the VPN"
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "Number of days to retain VPN logs"
  type        = number
  default     = 7
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "enable_database_access" {
  description = "Enable direct database access through VPN"
  type        = bool
  default     = true
}

variable "database_subnet_cidrs" {
  description = "CIDR blocks of database subnets for VPN routing"
  type        = list(string)
  default     = []
}

# Cross-VPC Access Configuration
variable "enable_cross_vpc_access" {
  description = "Enable access to other VPCs (staging, prod) from this VPN"
  type        = bool
  default     = false
}

variable "additional_vpc_associations" {
  description = "Additional VPCs to associate with this VPN endpoint"
  type = list(object({
    vpc_id      = string
    subnet_ids  = list(string)
    vpc_cidr    = string
    environment = string
  }))
  default = []
}