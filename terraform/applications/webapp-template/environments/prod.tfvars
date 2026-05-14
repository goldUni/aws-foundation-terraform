# Production Environment Configuration for WebApp Application

# Basic Configuration
environment = "prod"
aws_region  = "us-east-1"

# Domain Configuration (using internal domain like other apps)
domain_name            = "webapp.internal.example.com"
ssl_certificate_arn    = ""  # Leave empty for internal ALB

# Database Configuration (production-grade)
db_instance_class      = "db.r5.large"
db_allocated_storage   = 100
db_max_allocated_storage = 1000
db_name               = "webapp_prod"
db_username           = "webapp_admin"
enable_multi_az       = true
backup_retention_period = 30
enable_deletion_protection = true

# Redis Configuration (production cluster with failover)
redis_node_type       = "cache.r5.large"
redis_num_cache_nodes = 3

# ECS Configuration (production-scale resources)
# Container Image
container_image_tag = "v1.0.0"  # Use specific version tags in production
cpu                   = 2048
memory                = 4096
desired_count         = 3
min_capacity          = 2
max_capacity          = 20
cpu_target_value      = 65
memory_target_value   = 75

# Queue Workers (separate service for production scale)
enable_separate_queue_workers = true
queue_worker_cpu             = 1024
queue_worker_memory          = 2048
queue_worker_desired_count   = 2
queue_worker_min_capacity    = 1
queue_worker_max_capacity    = 10
queue_concurrency            = 10
queue_worker_concurrency     = 15

# Application Configuration
log_level              = "warn"
log_retention_days     = 90
default_ai_model       = "gpt-4"

# ALB Configuration
enable_alb_access_logs    = true
alb_access_logs_bucket    = "example-prod-access-logs"
enable_bull_board_access  = false  # Disabled in production for security

# S3 Configuration
enable_cloudfront      = true
enable_s3_notifications = true

# Email Configuration
ses_from_email = "noreply@example.com"

# Deployment Configuration
enable_blue_green_deployments = true

# Terraform State
terraform_state_bucket = "example-terraform-state"

# Tags
tags = {
  Project     = "WebApp"
  Environment = "Production"
  Owner       = "DevOps Team"
  CostCenter  = "Production"
  CreatedBy   = "Terraform"
  Purpose     = "Production Workload"
  Backup      = "Daily"
  Monitoring  = "Critical"
  Support     = "24x7"
}
