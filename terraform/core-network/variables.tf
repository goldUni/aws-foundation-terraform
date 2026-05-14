variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "terraform_state_bucket" {
  description = "S3 bucket for Terraform state"
  type        = string
}

variable "terraform_state_bucket_dev" {
  description = "S3 bucket for dev terraform state (used for cross-VPC access)"
  type        = string
  default     = ""
}

variable "terraform_state_bucket_staging" {
  description = "S3 bucket for staging terraform state (used for cross-VPC access)"
  type        = string
  default     = ""
}

variable "terraform_state_bucket_prod" {
  description = "S3 bucket for prod terraform state (used for cross-VPC access)"
  type        = string
  default     = ""
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "vpc_cidr" {
  description = "DEPRECATED: Use override_vpc_cidr instead. This is kept for backward compatibility."
  type        = string
  default     = ""
}

variable "override_vpc_cidr" {
  description = "Override dynamically generated VPC CIDR with custom value (leave empty for dynamic generation)"
  type        = string
  default     = ""
}

variable "ip_generation_version" {
  description = "Version of IP generation algorithm (change to regenerate IPs)"
  type        = string
  default     = "v1.0"
}

variable "use_class_a" {
  description = "Use Class A private range (10.x.x.x) instead of Class B (172.x.x.x)"
  type        = bool
  default     = true
}

variable "custom_subnet_allocation" {
  description = "Custom subnet CIDR blocks (overrides dynamic generation)"
  type = object({
    public        = optional(list(string))
    private_app   = optional(list(string))
    private_db    = optional(list(string))
    private_cache = optional(list(string))
  })
  default = {}
}

variable "enable_ip_validation" {
  description = "Enable validation of generated IP ranges"
  type        = bool
  default     = true
}

variable "store_allocation_in_ssm" {
  description = "Store IP allocation metadata in AWS Systems Manager Parameter Store"
  type        = bool
  default     = true
}

variable "generate_allocation_report" {
  description = "Generate local IP allocation report file"
  type        = bool
  default     = false
}

variable "enable_ipv6" {
  description = "Enable IPv6 support"
  type        = bool
  default     = true
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames in VPC"
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Enable DNS support in VPC"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway for all private subnets (cost optimization for dev)"
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs"
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "VPC Flow Logs retention period"
  type        = number
  default     = 7
}

variable "tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
}

variable "application" {
  description = "Application name"
  type        = string
}

variable "enable_private_hosted_zone" {
  description = "Create Route53 private hosted zone"
  type        = bool
  default     = true
}

variable "private_domain_name" {
  description = "Private domain name for Route53 hosted zone"
  type        = string
  default     = "internal.example.com"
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

# VPN Configuration
variable "enable_vpn" {
  description = "Enable AWS Client VPN"
  type        = bool
  default     = false
}

variable "vpn_cidr_block" {
  description = "CIDR block for VPN clients (must not overlap with VPC CIDR)"
  type        = string
  default     = "10.100.0.0/22"
}

variable "vpn_enable_cross_vpc_access" {
  description = "Enable dev VPN to access staging and prod VPCs"
  type        = bool
  default     = false
}

variable "vpn_split_tunnel" {
  description = "Enable split tunneling (route only VPC traffic through VPN)"
  type        = bool
  default     = true
}

variable "vpn_enable_internet_access" {
  description = "Allow VPN clients to access the internet through the VPN"
  type        = bool
  default     = false
}

variable "allowed_security_group_ids" {
  description = "List of security group IDs allowed to access the ALB (e.g., cloudflared tunnel security group)"
  type        = list(string)
  default     = []
}
