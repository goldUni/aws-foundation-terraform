terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = local.common_tags
  }
}

module "ip_management" {
  source = "./modules/ip-management"

  project_name               = var.project_name
  environment                = var.environment
  region                     = var.region
  ip_generation_version      = var.ip_generation_version
  override_vpc_cidr          = var.override_vpc_cidr
  use_class_a                = var.use_class_a
  custom_subnet_allocation   = var.custom_subnet_allocation
  enable_ip_validation       = var.enable_ip_validation
  store_allocation_in_ssm    = var.store_allocation_in_ssm
  generate_allocation_report = var.generate_allocation_report
  tags                       = local.common_tags
}

module "vpc" {
  source = "./modules/vpc"

  vpc_cidr                   = local.vpc_cidr
  project_name               = var.project_name
  environment                = var.environment
  enable_dns_hostnames       = var.enable_dns_hostnames
  enable_dns_support         = var.enable_dns_support
  enable_ipv6                = var.enable_ipv6
  enable_flow_logs           = var.enable_flow_logs
  flow_logs_retention_days   = var.flow_logs_retention_days
  enable_private_hosted_zone = var.enable_private_hosted_zone
  private_domain_name        = var.private_domain_name
  tags                       = local.common_tags
}

module "subnets" {
  source = "./modules/subnets"

  vpc_id                     = module.vpc.vpc_id
  vpc_ipv6_cidr_block        = module.vpc.vpc_ipv6_cidr
  project_name               = var.project_name
  environment                = var.environment
  availability_zones         = var.availability_zones
  public_subnet_cidrs        = local.subnet_cidrs.public
  private_app_subnet_cidrs   = local.subnet_cidrs.private_app
  private_db_subnet_cidrs    = local.subnet_cidrs.private_db
  private_cache_subnet_cidrs = local.subnet_cidrs.private_cache
  enable_ipv6                = var.enable_ipv6
  eks_public_subnet_tags     = local.eks_subnet_tags.public
  eks_private_subnet_tags    = local.eks_subnet_tags.private
  tags                       = local.common_tags
}

module "nat_gateway" {
  source = "./modules/nat-gateway"

  vpc_id                   = module.vpc.vpc_id
  project_name             = var.project_name
  environment              = var.environment
  availability_zones       = var.availability_zones
  public_subnet_ids        = module.subnets.public_subnet_ids
  private_app_subnet_ids   = module.subnets.private_app_subnet_ids
  private_db_subnet_ids    = module.subnets.private_db_subnet_ids
  private_cache_subnet_ids = module.subnets.private_cache_subnet_ids
  internet_gateway_id      = module.vpc.internet_gateway_id
  single_nat_gateway       = var.single_nat_gateway
  nat_gateway_count        = local.nat_gateway_count
  enable_ipv6              = var.enable_ipv6
  tags                     = local.common_tags
}

module "security_groups" {
  source = "./modules/security-groups"

  vpc_id                     = module.vpc.vpc_id
  vpc_cidr                   = module.vpc.vpc_cidr
  project_name               = var.project_name
  environment                = var.environment
  app_port                   = 8080
  db_ports                   = [3306, 5432]  # MySQL and PostgreSQL
  cache_port                 = 6379
  create_bastion_sg          = false
  bastion_allowed_cidrs      = []
  private_app_subnet_cidrs   = module.subnets.private_app_subnet_cidrs
  allow_http_from_internet   = false
  enable_cloudfront_access   = false
  health_check_cidrs         = []
  health_check_port          = 80
  vpn_cidr_block             = var.enable_vpn ? module.ip_management.vpn_cidr : ""

  # Allow dev VPN and dev VPC access to staging/prod (cross-VPC VPN access)
  # Include both VPN CIDR and VPC CIDR since traffic crosses VPC peering with VPC source IP
  additional_vpn_cidrs       = var.environment != "dev" && length(data.terraform_remote_state.dev_network) > 0 ? [
    data.terraform_remote_state.dev_network[0].outputs.vpn_cidr_block,
    data.terraform_remote_state.dev_network[0].outputs.vpc_cidr
  ] : []

  # Allow specific security groups to access ALB (e.g., Cloudflare Tunnel)
  allowed_security_group_ids = var.allowed_security_group_ids

  tags                       = local.common_tags
}

module "network_acls" {
  source = "./modules/network-acls"

  vpc_id                     = module.vpc.vpc_id
  vpc_cidr                   = module.vpc.vpc_cidr
  project_name               = var.project_name
  environment                = var.environment
  public_subnet_ids          = module.subnets.public_subnet_ids
  private_app_subnet_ids     = module.subnets.private_app_subnet_ids
  private_db_subnet_ids      = module.subnets.private_db_subnet_ids
  private_cache_subnet_ids   = module.subnets.private_cache_subnet_ids
  app_port                   = 8080
  db_ports                   = [3306, 5432]  # MySQL and PostgreSQL
  cache_port                 = 6379
  allow_icmp                 = false
  allow_ssh_to_public        = false
  enable_bastion_access      = false
  allow_http_outbound        = true
  vpn_cidr                   = var.enable_vpn ? module.ip_management.vpn_cidr : ""
  # Allow dev VPN and dev VPC access to staging/prod (cross-VPC VPN access)
  # Include both VPN CIDR and VPC CIDR since traffic crosses VPC peering with VPC source IP
  additional_vpn_cidrs       = var.environment != "dev" && length(data.terraform_remote_state.dev_network) > 0 ? [
    data.terraform_remote_state.dev_network[0].outputs.vpn_cidr_block,
    data.terraform_remote_state.dev_network[0].outputs.vpc_cidr
  ] : []
  tags                       = local.common_tags
}

module "monitoring" {
  source = "./modules/monitoring"

  project_name                = var.project_name
  environment                 = var.environment
  region                      = var.region
  enable_cloudwatch_dashboard = var.enable_cloudwatch_dashboard
  enable_aws_config           = var.enable_aws_config
  tags                        = local.common_tags
}

# Data sources for cross-environment VPC access (dev VPN accessing staging/prod)
data "terraform_remote_state" "staging_network" {
  count   = var.environment == "dev" && var.enable_vpn && var.vpn_enable_cross_vpc_access ? 1 : 0
  backend = "s3"

  config = {
    bucket = var.terraform_state_bucket_staging
    key    = "infrastructure/core-network/staging/terraform.tfstate"
    region = var.region
  }
}

# Data source for dev network (when in staging/prod) to get VPN CIDR for security groups
# This allows staging/prod to accept connections from dev VPN without hardcoding IPs
data "terraform_remote_state" "dev_network" {
  count   = var.environment != "dev" ? 1 : 0
  backend = "s3"

  config = {
    bucket = var.terraform_state_bucket_dev
    key    = "infrastructure/core-network/dev/terraform.tfstate"
    region = var.region
  }
}

# Client VPN Module
module "vpn" {
  source = "./modules/vpn"
  count  = var.enable_vpn ? 1 : 0

  project_name           = var.project_name
  environment            = var.environment
  vpc_id                 = module.vpc.vpc_id
  vpc_cidr               = module.vpc.vpc_cidr
  subnet_ids             = module.subnets.private_app_subnet_ids
  vpn_cidr_block         = module.ip_management.vpn_cidr
  split_tunnel           = var.vpn_split_tunnel
  enable_internet_access = var.vpn_enable_internet_access
  log_retention_days     = 7

  # DNS servers - VPC DNS + public DNS
  dns_servers = [
    cidrhost(module.vpc.vpc_cidr, 2),  # VPC DNS
    "8.8.8.8",                         # Google DNS
    "8.8.4.4"                          # Google DNS secondary
  ]

  # Enable database access through VPN
  enable_database_access = true
  database_subnet_cidrs  = module.subnets.private_db_subnet_cidrs

  # Cross-VPC access for dev VPN to staging/prod
  enable_cross_vpc_access = var.environment == "dev" && var.vpn_enable_cross_vpc_access
  additional_vpc_associations = var.environment == "dev" && var.vpn_enable_cross_vpc_access ? concat(
    length(data.terraform_remote_state.staging_network) > 0 && try(data.terraform_remote_state.staging_network[0].outputs.vpc_id, null) != null ? [{
      vpc_id      = data.terraform_remote_state.staging_network[0].outputs.vpc_id
      subnet_ids  = data.terraform_remote_state.staging_network[0].outputs.subnet_ids.private_app
      vpc_cidr    = data.terraform_remote_state.staging_network[0].outputs.vpc_cidr
      environment = "staging"
    }] : [],
    length(data.terraform_remote_state.prod_network) > 0 && try(data.terraform_remote_state.prod_network[0].outputs.vpc_id, null) != null ? [{
      vpc_id      = data.terraform_remote_state.prod_network[0].outputs.vpc_id
      subnet_ids  = data.terraform_remote_state.prod_network[0].outputs.subnet_ids.private_app
      vpc_cidr    = data.terraform_remote_state.prod_network[0].outputs.vpc_cidr
      environment = "prod"
    }] : []
  ) : []

  tags = local.common_tags
}

# VPC Peering Module - Enable VPN access across environments
module "vpc_peering" {
  source = "./modules/vpc-peering"
  count  = var.environment == "dev" && var.vpn_enable_cross_vpc_access ? 1 : 0

  project_name             = var.project_name
  environment              = var.environment
  vpc_id                   = module.vpc.vpc_id
  vpc_cidr                 = module.vpc.vpc_cidr
  private_route_table_ids  = module.nat_gateway.private_route_table_ids
  public_route_table_ids   = [module.nat_gateway.public_route_table_id]  # VPN endpoint is in public subnets

  # Peer VPCs from remote state
  peer_vpcs = concat(
    length(data.terraform_remote_state.staging_network) > 0 && try(data.terraform_remote_state.staging_network[0].outputs.vpc_id, null) != null ? [{
      vpc_id                  = data.terraform_remote_state.staging_network[0].outputs.vpc_id
      vpc_cidr                = data.terraform_remote_state.staging_network[0].outputs.vpc_cidr
      environment             = "staging"
      private_route_table_ids = data.terraform_remote_state.staging_network[0].outputs.route_table_ids.private
    }] : [],
    length(data.terraform_remote_state.prod_network) > 0 && try(data.terraform_remote_state.prod_network[0].outputs.vpc_id, null) != null ? [{
      vpc_id                  = data.terraform_remote_state.prod_network[0].outputs.vpc_id
      vpc_cidr                = data.terraform_remote_state.prod_network[0].outputs.vpc_cidr
      environment             = "prod"
      private_route_table_ids = data.terraform_remote_state.prod_network[0].outputs.route_table_ids.private
    }] : []
  )

  tags = local.common_tags
}
