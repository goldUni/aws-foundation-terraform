# WebApp Application Infrastructure
# NestJS-based web application with AI-powered features

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }

  backend "s3" {
    # Backend configuration will be provided via -backend-config flags
  }
}

# AWS Provider Configuration
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

# Data sources for shared infrastructure
data "terraform_remote_state" "core_network" {
  backend = "s3"
  config = {
    bucket = var.terraform_state_bucket
    key    = "infrastructure/core-network/${var.environment}/terraform.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "shared_services" {
  backend = "s3"
  config = {
    bucket = var.terraform_state_bucket
    key    = "shared-services/${var.environment}/terraform.tfstate"
    region = var.aws_region
  }
}

# Data sources for current AWS account and region
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

# Look up the imported certificate that includes all our internal domains
# This certificate includes dev-webapp.internal.example.com
data "aws_acm_certificate" "internal_services" {
  domain      = "dev.internal.example.com"
  statuses    = ["ISSUED"]
  most_recent = true
}

# Local values for naming and tagging
locals {
  application_name = "webapp"

  # Get shared resources from remote state
  vpc_id                = data.terraform_remote_state.core_network.outputs.vpc_id
  private_subnet_ids    = data.terraform_remote_state.core_network.outputs.subnet_ids.private_app
  database_subnet_ids   = data.terraform_remote_state.core_network.outputs.subnet_ids.private_db
  public_subnet_ids     = data.terraform_remote_state.core_network.outputs.subnet_ids.public
  ecs_cluster_id        = data.terraform_remote_state.shared_services.outputs.ecs_cluster_id
  ecs_cluster_name      = data.terraform_remote_state.shared_services.outputs.ecs_cluster_name
  shared_kms_key_arn    = data.terraform_remote_state.shared_services.outputs.kms_key_arn

  # Get shared security groups
  alb_security_group_id      = data.terraform_remote_state.core_network.outputs.security_group_ids.alb
  app_security_group_id      = data.terraform_remote_state.core_network.outputs.security_group_ids.app

  # Service Discovery (optional - may be null in dev)
  service_discovery_namespace_id   = try(data.terraform_remote_state.shared_services.outputs.ecs_service_discovery_namespace_id, null)
  service_discovery_namespace_name = try(data.terraform_remote_state.shared_services.outputs.ecs_service_discovery_namespace_name, null)
  database_security_group_id = data.terraform_remote_state.core_network.outputs.security_group_ids.database

  # Use the unified certificate for internal services (with fallback)
  certificate_arn = var.ssl_certificate_arn != "" ? var.ssl_certificate_arn : try(data.aws_acm_certificate.internal_services.arn, "")
  # Enable HTTPS when we have a certificate
  enable_https = (local.certificate_arn != "" || strcontains(var.domain_name, "internal.example.com"))

  # Naming convention
  name_base = "${var.environment}-${local.application_name}"

  # Common tags
  common_tags = merge(var.tags, {
    Application = local.application_name
    Environment = var.environment
    Component   = "application"
    ManagedBy   = "terraform"
  })
}

# Application Security Module
module "app_security" {
  source = "../../modules/application-security"

  project_name     = var.project_name
  environment      = var.environment
  application_name = local.application_name

  # KMS Configuration
  create_database_kms_key = true
  create_secrets_kms_key  = true
  shared_kms_key_arn      = local.shared_kms_key_arn

  # Application roles that need access (populated after ECS roles are created)
  application_role_arns = [
    aws_iam_role.ecs_task_role.arn,
    aws_iam_role.ecs_execution_role.arn
  ]

  # Application manages its own parameters and secrets
  # Only create infrastructure-related resources
  application_parameters = {}

  # No secrets to create - application manages its own through AWS SDK
  application_secret_names = []

  # Database credentials are managed by the application
  create_database_credentials_secret = false
  generate_database_password         = false

  tags = local.common_tags
}
