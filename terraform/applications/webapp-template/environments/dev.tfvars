# Development Environment Configuration for WebApp Application

# Basic Configuration
environment = "dev"
aws_region  = "us-east-1"

# Domain Configuration (using internal domain like other apps)
domain_name            = "dev-webapp.internal.example.com"
ssl_certificate_arn    = ""  # Will be populated from shared-services internal certificate

# Database Configuration (smaller instances for development)
db_instance_class      = "db.t3.small"
db_allocated_storage   = 20
db_max_allocated_storage = 50
db_name               = "webapp_dev"
db_username           = "webapp_admin"
enable_multi_az       = false
backup_retention_period = 1
enable_deletion_protection = false

# Redis Configuration (minimal for development)
redis_node_type       = "cache.t3.micro"
redis_num_cache_nodes = 1

# ECS Configuration (smaller resources for development)
# Container Image
container_image_tag = "latest"
cpu                   = 512
memory                = 1024
desired_count         = 1
min_capacity          = 1
max_capacity          = 3
cpu_target_value      = 75
memory_target_value   = 85

# Queue Workers (disabled - Bull processors run within main app)
enable_separate_queue_workers = false
queue_concurrency            = 1  # Process one request at a time

# Application Configuration
log_level              = "debug"
log_retention_days     = 7
default_ai_model       = "gpt-3.5-turbo"

# ALB Configuration
enable_alb_access_logs    = false
enable_bull_board_access  = true

# S3 Configuration
enable_cloudfront      = false
enable_s3_notifications = false

# Email Configuration
ses_from_email = "noreply@example.com"

# Deployment Configuration
enable_blue_green_deployments = false

# Terraform State
terraform_state_bucket = "example-terraform-state"

# Tags
tags = {
  Project     = "WebApp"
  Environment = "Development"
  Owner       = "DevOps Team"
  CostCenter  = "Engineering"
  CreatedBy   = "Terraform"
  Purpose     = "Development and Testing"
}
