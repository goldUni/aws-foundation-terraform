output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "Dynamically generated CIDR block of the VPC"
  value       = module.ip_management.vpc_cidr
}

output "vpc_ipv6_cidr" {
  description = "IPv6 CIDR block of the VPC"
  value       = module.vpc.vpc_ipv6_cidr
}

output "private_hosted_zone_id" {
  description = "ID of the Route53 private hosted zone"
  value       = module.vpc.private_hosted_zone_id
}

output "subnet_ids" {
  description = "IDs of all subnets by tier"
  value = {
    public        = module.subnets.public_subnet_ids
    private_app   = module.subnets.private_app_subnet_ids
    private_db    = module.subnets.private_db_subnet_ids
    private_cache = module.subnets.private_cache_subnet_ids
  }
}

output "subnet_cidrs" {
  description = "CIDR blocks of all subnets by tier"
  value = {
    public        = module.subnets.public_subnet_cidrs
    private_app   = module.subnets.private_app_subnet_cidrs
    private_db    = module.subnets.private_db_subnet_cidrs
    private_cache = module.subnets.private_cache_subnet_cidrs
  }
}

output "db_subnet_group_name" {
  description = "Name of the database subnet group"
  value       = module.subnets.db_subnet_group_name
}

output "elasticache_subnet_group_name" {
  description = "Name of the ElastiCache subnet group"
  value       = module.subnets.elasticache_subnet_group_name
}

output "security_group_ids" {
  description = "IDs of all security groups"
  value       = module.security_groups.security_group_ids
}

output "nat_gateway_ids" {
  description = "IDs of the NAT Gateways"
  value       = module.nat_gateway.nat_gateway_ids
}

output "nat_gateway_public_ips" {
  description = "Public IPs of the NAT Gateways"
  value       = module.nat_gateway.nat_gateway_public_ips
}

output "route_table_ids" {
  description = "IDs of all route tables"
  value = {
    public  = module.nat_gateway.public_route_table_id
    private = module.nat_gateway.private_route_table_ids
  }
}

output "private_route_table_ids" {
  description = "IDs of private route tables (for VPC peering)"
  value       = module.nat_gateway.private_route_table_ids
}

output "cloudwatch_dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value       = module.monitoring.dashboard_url
}

output "aws_config_recorder_name" {
  description = "Name of the AWS Config recorder"
  value       = module.monitoring.config_recorder_name
}

output "flow_log_group_name" {
  description = "Name of the CloudWatch Log Group for VPC Flow Logs"
  value       = module.vpc.flow_log_group_name
}

output "ip_allocation_metadata" {
  description = "IP allocation metadata for documentation and troubleshooting"
  value       = module.ip_management.allocation_metadata
  sensitive   = false
}

output "ip_generation_method" {
  description = "Method used to generate IP ranges (dynamic_generation or manual_override)"
  value       = module.ip_management.generation_method
}

output "is_dynamically_generated" {
  description = "Whether IP ranges were dynamically generated"
  value       = module.ip_management.is_dynamically_generated
}

output "ssm_ip_allocation_parameter" {
  description = "SSM Parameter name where IP allocation metadata is stored"
  value       = module.ip_management.ssm_parameter_name
}

output "vpn_cidr_block" {
  description = "CIDR block for VPN clients (for cross-environment security group rules)"
  value       = var.enable_vpn ? module.ip_management.vpn_cidr : ""
}
