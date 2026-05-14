output "vpc_cidr" {
  description = "Generated or overridden VPC CIDR block"
  value       = local.vpc_cidr
}

output "subnet_cidrs" {
  description = "Generated subnet CIDR blocks for all tiers"
  value       = local.subnet_ranges
}

output "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  value       = local.subnet_ranges.public
}

output "private_app_subnet_cidrs" {
  description = "CIDR blocks for private app subnets"
  value       = local.subnet_ranges.private_app
}

output "private_db_subnet_cidrs" {
  description = "CIDR blocks for private database subnets"
  value       = local.subnet_ranges.private_db
}

output "private_cache_subnet_cidrs" {
  description = "CIDR blocks for private cache subnets"
  value       = local.subnet_ranges.private_cache
}

output "allocation_metadata" {
  description = "IP allocation metadata for documentation and troubleshooting"
  value       = local.allocation_metadata
}

output "generation_method" {
  description = "Method used to generate IP ranges"
  value       = var.override_vpc_cidr != "" ? "manual_override" : "dynamic_generation"
}

output "network_segments" {
  description = "Network segment details for debugging"
  value = {
    vpc_base           = local.vpc_base
    second_octet       = local.final_second_octet
    environment_offset = local.environment_offsets[var.environment]
  }
  sensitive = false
}

output "ssm_parameter_name" {
  description = "SSM Parameter name where IP allocation is stored"
  value       = var.store_allocation_in_ssm ? "/${var.project_name}/${var.environment}/network/ip-allocation" : null
}

output "is_dynamically_generated" {
  description = "Whether IP ranges were dynamically generated"
  value       = var.override_vpc_cidr == "" ? true : false
}

output "vpn_cidr" {
  description = "Generated VPN client CIDR block (non-overlapping with VPC)"
  value       = local.vpn_cidr
}