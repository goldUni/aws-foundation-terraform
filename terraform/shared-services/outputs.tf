# ECS Cluster Outputs
output "ecs_cluster_id" {
  description = "ID of the ECS cluster"
  value       = module.ecs_cluster.cluster_id
}

output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = module.ecs_cluster.cluster_name
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = module.ecs_cluster.cluster_arn
}

output "ecs_service_discovery_namespace_id" {
  description = "Service discovery namespace ID"
  value       = module.ecs_cluster.service_discovery_namespace_id
}

output "ecs_service_discovery_namespace_name" {
  description = "Service discovery namespace name"
  value       = module.ecs_cluster.service_discovery_namespace_name
}

# ECR Registry Outputs
output "ecr_application_repository_urls" {
  description = "Map of ECR application repository URLs"
  value       = module.ecr_registry.application_repository_urls
}

output "ecr_application_repository_arns" {
  description = "Map of ECR application repository ARNs"
  value       = module.ecr_registry.application_repository_arns
}

output "ecr_operations_role_arn" {
  description = "ARN of the ECR operations IAM role"
  value       = module.ecr_registry.ecr_operations_role_arn
}


# Monitoring Stack Outputs
output "cloudwatch_dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value       = module.monitoring_stack.dashboard_url
}

output "sns_topic_critical_arn" {
  description = "ARN of the critical alerts SNS topic"
  value       = module.monitoring_stack.critical_alerts_topic_arn
}

output "sns_topic_warning_arn" {
  description = "ARN of the warning alerts SNS topic"
  value       = module.monitoring_stack.warning_alerts_topic_arn
}

output "log_group_arns" {
  description = "Map of log group names to their ARNs"
  value       = module.monitoring_stack.log_group_arns
}

# S3 Infrastructure Outputs
output "s3_logging_bucket_name" {
  description = "S3 bucket name for centralized logging"
  value       = module.s3_infrastructure.logging_bucket_name
}

output "s3_backups_bucket_name" {
  description = "S3 bucket name for backups"
  value       = module.s3_infrastructure.backups_bucket_name
}

output "s3_static_assets_bucket_name" {
  description = "S3 bucket name for static assets"
  value       = module.s3_infrastructure.static_assets_bucket_name
}

output "s3_temp_uploads_bucket_name" {
  description = "S3 bucket name for temporary uploads"
  value       = module.s3_infrastructure.temp_uploads_bucket_name
}

# Security Services Outputs
output "kms_key_arn" {
  description = "ARN of the shared KMS key"
  value       = module.security_services.general_kms_key_arn
}

output "kms_key_id" {
  description = "ID of the shared KMS key"
  value       = module.security_services.general_kms_key_id
}

output "acm_certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = module.security_services.wildcard_certificate_arn
}

output "internal_certificate_arn" {
  description = "ARN of the internal self-signed certificate for internal.example.com"
  value       = module.security_services.internal_certificate_arn
}

output "domain_certificate_arns" {
  description = "Map of domain certificate ARNs"
  value       = module.security_services.domain_certificate_arns
}

output "available_certificates" {
  description = "All available certificate ARNs"
  value       = module.security_services.available_certificates
}

output "waf_web_acl_arn" {
  description = "ARN of the WAF Web ACL"
  value       = module.security_services.waf_web_acl_arn
}

output "waf_web_acl_id" {
  description = "ID of the WAF Web ACL"
  value       = module.security_services.waf_web_acl_id
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector"
  value       = module.security_services.guardduty_detector_id
}

output "security_hub_account_id" {
  description = "Account ID where Security Hub is enabled"
  value       = module.security_services.security_hub_account_id
}

output "shared_parameter_arns" {
  description = "Map of shared parameter names to their ARNs"
  value       = module.security_services.parameter_store_parameters
}

output "shared_secret_arns" {
  description = "Map of shared secret names to their ARNs"
  value       = module.security_services.secrets_manager_secrets
}
