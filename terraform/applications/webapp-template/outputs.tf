# Outputs for WebApp Application Infrastructure

# Application Endpoints
output "application_url" {
  description = "Application URL"
  value       = "https://${var.domain_name}"
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = aws_lb.app.dns_name
}

output "alb_zone_id" {
  description = "ALB hosted zone ID"
  value       = aws_lb.app.zone_id
}

output "alb_arn" {
  description = "ALB ARN"
  value       = aws_lb.app.arn
}

# Bull Board Monitoring
output "bull_board_url" {
  description = "Bull Board monitoring URL"
  value       = var.enable_bull_board_access ? "https://${var.domain_name}/admin/queues" : "Not enabled"
}

output "api_docs_url" {
  description = "API documentation URL"
  value       = "https://${var.domain_name}/api/docs"
}

output "health_check_url" {
  description = "Health check URL"
  value       = "https://${var.domain_name}/api/health"
}

# Database Information
output "database_endpoint" {
  description = "RDS database endpoint"
  value       = aws_db_instance.webapp.endpoint
  sensitive   = false
}

output "database_port" {
  description = "RDS database port"
  value       = aws_db_instance.webapp.port
}

output "database_name" {
  description = "Database name"
  value       = aws_db_instance.webapp.db_name
}

output "database_identifier" {
  description = "RDS instance identifier"
  value       = aws_db_instance.webapp.identifier
}

# Redis Information
output "redis_primary_endpoint" {
  description = "Redis primary endpoint"
  value       = aws_elasticache_replication_group.redis.primary_endpoint_address
  sensitive   = false
}

output "redis_port" {
  description = "Redis port"
  value       = aws_elasticache_replication_group.redis.port
}

output "redis_cluster_id" {
  description = "Redis cluster identifier"
  value       = aws_elasticache_replication_group.redis.replication_group_id
}

# S3 Storage Information
output "s3_bucket_name" {
  description = "S3 bucket name for application storage"
  value       = aws_s3_bucket.app_storage.bucket
}

output "s3_bucket_arn" {
  description = "S3 bucket ARN"
  value       = aws_s3_bucket.app_storage.arn
}

output "s3_bucket_region" {
  description = "S3 bucket region"
  value       = aws_s3_bucket.app_storage.region
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name"
  value       = var.enable_cloudfront ? aws_cloudfront_distribution.app_cdn[0].domain_name : "CloudFront not enabled"
}

# ECS Information
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = local.ecs_cluster_name
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = aws_ecs_service.app.name
}

output "ecs_task_definition_arn" {
  description = "ECS task definition ARN"
  value       = aws_ecs_task_definition.app.arn
}

output "ecs_service_arn" {
  description = "ECS service ARN"
  value       = aws_ecs_service.app.id
}

output "queue_worker_service_name" {
  description = "Queue worker service name"
  value       = var.enable_separate_queue_workers ? aws_ecs_service.queue_worker[0].name : "Queue workers not enabled"
}

# IAM Role Information
output "ecs_task_role_arn" {
  description = "ECS task role ARN"
  value       = aws_iam_role.ecs_task_role.arn
}

output "ecs_execution_role_arn" {
  description = "ECS execution role ARN"
  value       = aws_iam_role.ecs_execution_role.arn
}

# Security Information
output "application_security_kms_key_arn" {
  description = "Application security KMS key ARN"
  value       = module.app_security.effective_secrets_kms_key_arn
  sensitive   = false
}

output "database_kms_key_arn" {
  description = "Database KMS key ARN"
  value       = module.app_security.effective_database_kms_key_arn
  sensitive   = false
}

# Application manages its own secrets through AWS SDK
# No secrets are created by Terraform

# Monitoring and Logging
output "cloudwatch_log_groups" {
  description = "CloudWatch log groups"
  value = {
    application   = aws_cloudwatch_log_group.app.name
    queue_worker  = aws_cloudwatch_log_group.queue_worker.name
    redis        = aws_cloudwatch_log_group.redis.name
  }
}

# Target Group Information (for ALB health checks)
output "alb_target_group_arn" {
  description = "ALB target group ARN"
  value       = aws_lb_target_group.app.arn
}

output "bull_board_target_group_arn" {
  description = "Bull Board target group ARN"
  value       = var.enable_bull_board_access ? aws_lb_target_group.bull_board[0].arn : "Not enabled"
}

# Auto Scaling Information
output "autoscaling_target_resource_id" {
  description = "Auto scaling target resource ID"
  value       = aws_appautoscaling_target.ecs_target.resource_id
}

# Network Information
output "vpc_id" {
  description = "VPC ID used by the application"
  value       = local.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs used by the application"
  value       = local.private_subnet_ids
}

output "security_group_ids" {
  description = "Security group IDs used by the application"
  value = {
    app      = local.app_security_group_id
    alb      = local.alb_security_group_id
    database = local.database_security_group_id
    redis    = aws_security_group.redis.id
  }
}

# Environment Information
output "environment" {
  description = "Environment name"
  value       = var.environment
}

output "application_name" {
  description = "Application name"
  value       = local.application_name
}

output "name_prefix" {
  description = "Resource name prefix"
  value       = local.name_base
}
