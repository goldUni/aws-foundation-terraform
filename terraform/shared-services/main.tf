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

provider "aws" {
  alias  = "replica"
  region = var.replica_region

  default_tags {
    tags = local.common_tags
  }
}

data "terraform_remote_state" "core_network" {
  backend = "s3"
  config = {
    bucket = var.terraform_state_bucket
    key    = "infrastructure/core-network/${var.environment}/terraform.tfstate"
    region = var.region
  }
}

locals {
  common_tags = merge(
    var.tags,
    {
      Environment = var.environment
      Project     = var.project_name
      Component   = "shared-services"
      Owner       = var.owner
      CostCenter  = var.cost_center
      ManagedBy   = "terraform"
    }
  )
}

module "ecs_cluster" {
  source = "./ecs-cluster"

  project_name             = var.project_name
  environment              = var.environment
  region                   = var.region
  vpc_id                   = data.terraform_remote_state.core_network.outputs.vpc_id
  private_subnet_ids       = data.terraform_remote_state.core_network.outputs.subnet_ids.private_app
  security_group_ids       = [data.terraform_remote_state.core_network.outputs.security_group_ids.app]
  enable_container_insights = var.enable_container_insights
  log_retention_days       = var.log_retention_days
  enable_fargate_spot      = var.enable_fargate_spot
  fargate_weight           = var.fargate_weight
  fargate_spot_weight      = var.fargate_spot_weight
  enable_service_discovery = var.enable_service_discovery
  enable_cluster_alarms    = var.enable_cluster_alarms
  cpu_alarm_threshold      = var.cpu_alarm_threshold
  memory_alarm_threshold   = var.memory_alarm_threshold
  alarm_sns_topic_arn      = var.alarm_sns_topic_arn

  tags = local.common_tags
}

module "ecr_registry" {
  source = "./ecr-registry"

  project_name                   = var.project_name
  environment                    = var.environment
  application_repositories       = var.application_repositories
  base_image_repositories        = var.base_image_repositories
  image_tag_mutability          = var.image_tag_mutability
  scan_on_push                  = var.scan_on_push
  encryption_type               = var.encryption_type
  kms_key_id                    = var.kms_key_id
  production_image_count        = var.production_image_count
  staging_image_count           = var.staging_image_count
  development_image_count       = var.development_image_count
  untagged_image_days          = var.untagged_image_days
  enable_cross_account_access   = var.enable_cross_account_access
  cross_account_arns           = var.cross_account_arns
  create_ecr_operations_role   = var.create_ecr_operations_role
  ecr_operations_role_arns     = var.ecr_operations_role_arns
  enable_ecr_logging           = var.enable_ecr_logging

  tags = local.common_tags
}

module "monitoring_stack" {
  source = "./monitoring-stack"

  project_name                    = var.project_name
  environment                     = var.environment
  region                          = var.region
  critical_alert_emails           = var.critical_alert_emails
  warning_alert_emails            = var.warning_alert_emails
  slack_webhook_url               = var.slack_webhook_url
  enable_rds_monitoring           = var.enable_rds_monitoring
  rds_instance_identifier         = var.rds_instance_identifier
  log_groups                      = var.log_groups
  enable_error_monitoring         = var.enable_error_monitoring
  error_rate_threshold            = var.error_rate_threshold
  health_check_urls               = var.health_check_urls
  enable_aws_config               = var.enable_aws_config
  enable_cost_monitoring          = var.enable_cost_monitoring
  monthly_budget_limit            = var.monthly_budget_limit
  budget_alert_threshold          = var.budget_alert_threshold
  response_time_threshold         = var.response_time_threshold
  enable_security_monitoring      = var.enable_security_monitoring
  failed_login_threshold          = var.failed_login_threshold

  tags = local.common_tags
}

module "s3_infrastructure" {
  source = "./s3-infrastructure"

  providers = {
    aws.replica = aws.replica
  }

  project_name                          = var.project_name
  environment                           = var.environment
  enable_versioning                     = var.enable_versioning
  alb_logs_retention_days              = var.alb_logs_retention_days
  cloudtrail_logs_retention_days       = var.cloudtrail_logs_retention_days
  application_logs_retention_days      = var.application_logs_retention_days
  logs_ia_transition_days              = var.logs_ia_transition_days
  logs_glacier_transition_days         = var.logs_glacier_transition_days
  enable_mfa_delete                    = var.enable_mfa_delete
  backup_retention_days                = var.backup_retention_days
  application_backup_retention_days    = var.application_backup_retention_days
  backup_ia_transition_days            = var.backup_ia_transition_days
  backup_glacier_transition_days       = var.backup_glacier_transition_days
  backup_deep_archive_transition_days  = var.backup_deep_archive_transition_days
  enable_static_assets_bucket          = var.enable_static_assets_bucket
  allow_public_static_assets           = var.allow_public_static_assets
  enable_cloudfront                    = var.enable_cloudfront
  enable_temp_uploads_bucket           = var.enable_temp_uploads_bucket
  temp_files_retention_days            = var.temp_files_retention_days
  enable_cross_region_replication      = var.enable_cross_region_replication
  replica_region                       = var.replica_region
  enable_s3_notifications              = var.enable_s3_notifications
  lambda_processors                    = var.lambda_processors
  sqs_processors                       = var.sqs_processors
  enable_intelligent_tiering           = var.enable_intelligent_tiering
  enable_request_payer                 = var.enable_request_payer
  enable_access_logging                = var.enable_access_logging
  access_log_target_prefix             = var.access_log_target_prefix
  enable_object_lock                   = var.enable_object_lock
  object_lock_retention_days           = var.object_lock_retention_days

  tags = local.common_tags
}

module "security_services" {
  source = "./security-services"

  project_name                            = var.project_name
  environment                             = var.environment
  kms_key_deletion_window                 = var.kms_key_deletion_window
  enable_kms_key_rotation                 = var.enable_kms_key_rotation
  create_wildcard_certificate             = var.create_wildcard_certificate
  domain_name                             = var.domain_name
  certificate_alternative_names           = var.certificate_alternative_names
  route53_zone_id                         = var.route53_zone_id
  enable_waf                              = var.enable_waf
  waf_rate_limit                          = var.waf_rate_limit
  enable_ip_reputation                    = var.enable_ip_reputation
  blocked_ip_addresses                    = var.blocked_ip_addresses
  enable_waf_logging                      = var.enable_waf_logging
  waf_log_retention_days                  = var.waf_log_retention_days
  shared_parameters                       = var.shared_parameters
  shared_secret_names                     = var.shared_secret_names
  enable_guardduty                        = var.enable_guardduty
  guardduty_finding_frequency             = var.guardduty_finding_frequency
  enable_guardduty_s3_protection          = var.enable_guardduty_s3_protection
  enable_guardduty_kubernetes_protection  = var.enable_guardduty_kubernetes_protection
  enable_guardduty_malware_protection     = var.enable_guardduty_malware_protection
  enable_security_hub                     = var.enable_security_hub
  enable_security_hub_default_standards   = var.enable_security_hub_default_standards
  enable_cis_standard                     = var.enable_cis_standard
  enable_foundational_standard            = var.enable_foundational_standard
  create_internal_certificate             = var.create_internal_certificate
  internal_domain_name                    = var.internal_domain_name
  internal_certificate_validity_hours     = var.internal_certificate_validity_hours
  use_private_ca                          = var.use_private_ca
  create_internal_public_certificate      = var.create_internal_public_certificate
  internal_public_domain_name             = var.internal_public_domain_name
  public_domain_zone_id                   = var.public_domain_zone_id
  domain_certificates                     = var.domain_certificates

  tags = local.common_tags
}
