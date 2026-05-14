# Staging Environment Configuration for WebApp Application

# Basic Configuration
environment = "staging"
aws_region  = "us-east-1"

# Domain Configuration (using internal domain like other apps)
domain_name            = "staging-webapp.internal.example.com"
ssl_certificate_arn    = ""  # Leave empty for internal ALB

# Database Configuration (production-like but smaller)
db_instance_class      = "db.t3.medium"
db_allocated_storage   = 50
db_max_allocated_storage = 200
db_name               = "webapp_staging"
db_username           = "webapp_admin"
enable_multi_az       = true
backup_retention_period = 7
enable_deletion_protection = false

# Redis Configuration (small cluster for staging)
redis_node_type       = "cache.t3.small"
redis_num_cache_nodes = 2

# ECS Configuration (moderate resources for staging)
# Container Image
container_image_tag = "latest"
cpu                   = 1024
memory                = 2048
desired_count         = 1  # Temporarily reduced to 1 due to vCPU limits - increase after quota increase
min_capacity          = 1
max_capacity          = 5
cpu_target_value      = 70
memory_target_value   = 80

# Queue Workers (enabled for staging to test production behavior)
enable_separate_queue_workers = false
queue_worker_cpu             = 512
queue_worker_memory          = 1024
queue_worker_desired_count   = 1
queue_worker_min_capacity    = 1
queue_worker_max_capacity    = 3
queue_concurrency            = 5
queue_worker_concurrency     = 8

# Application Configuration
log_level              = "info"
log_retention_days     = 14
default_ai_model       = "gpt-4"

# ALB Configuration
enable_alb_access_logs    = false  # Disabled - use CloudWatch logs instead
alb_access_logs_bucket    = ""
enable_bull_board_access  = true

# S3 Configuration
enable_cloudfront      = false
enable_s3_notifications = false

# Email Configuration
ses_from_email = "staging@example.com"

# Deployment Configuration
enable_blue_green_deployments = true

# Terraform State
terraform_state_bucket = "example-terraform-state-staging"

# Tags
tags = {
  Project     = "WebApp"
  Environment = "Staging"
  Owner       = "DevOps Team"
  CostCenter  = "Engineering"
  CreatedBy   = "Terraform"
  Purpose     = "Pre-production Testing"
  Backup      = "Daily"
}
