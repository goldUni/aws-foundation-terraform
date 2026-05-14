# Variables for WebApp Application Infrastructure

# Basic Configuration
variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "example"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "terraform_state_bucket" {
  description = "S3 bucket for Terraform state"
  type        = string
}

# Domain and SSL Configuration
variable "domain_name" {
  description = "Domain name for the WebApp application"
  type        = string
}

variable "ssl_certificate_arn" {
  description = "ARN of the SSL certificate for HTTPS"
  type        = string
}

# Database Configuration
variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.medium"
  validation {
    condition = contains([
      "db.t3.micro", "db.t3.small", "db.t3.medium", "db.t3.large", "db.t3.xlarge", "db.t3.2xlarge",
      "db.r5.large", "db.r5.xlarge", "db.r5.2xlarge", "db.r5.4xlarge",
      "db.m5.large", "db.m5.xlarge", "db.m5.2xlarge", "db.m5.4xlarge"
    ], var.db_instance_class)
    error_message = "DB instance class must be a valid RDS instance type."
  }
}

variable "db_allocated_storage" {
  description = "Initial storage allocation for RDS instance (GB)"
  type        = number
  default     = 20
  validation {
    condition     = var.db_allocated_storage >= 20 && var.db_allocated_storage <= 65536
    error_message = "DB allocated storage must be between 20 and 65536 GB."
  }
}

variable "db_max_allocated_storage" {
  description = "Maximum storage allocation for RDS instance (GB)"
  type        = number
  default     = 100
  validation {
    condition     = var.db_max_allocated_storage >= 20
    error_message = "DB max allocated storage must be at least 20 GB."
  }
}

variable "db_name" {
  description = "Name of the database"
  type        = string
  default     = "webapp"
  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]*$", var.db_name))
    error_message = "Database name must start with a letter and contain only alphanumeric characters and underscores."
  }
}

variable "db_username" {
  description = "Master username for the database"
  type        = string
  default     = "webapp_admin"
  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]*$", var.db_username))
    error_message = "Database username must start with a letter and contain only alphanumeric characters and underscores."
  }
}

variable "enable_multi_az" {
  description = "Enable Multi-AZ deployment for RDS"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Backup retention period (days)"
  type        = number
  default     = 7
  validation {
    condition     = var.backup_retention_period >= 0 && var.backup_retention_period <= 35
    error_message = "Backup retention period must be between 0 and 35 days."
  }
}

variable "backup_window" {
  description = "Backup window (UTC)"
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Maintenance window (UTC)"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection for RDS instance"
  type        = bool
  default     = false
}

# Redis Configuration
variable "redis_node_type" {
  description = "ElastiCache Redis node type"
  type        = string
  default     = "cache.t3.micro"
  validation {
    condition = contains([
      "cache.t3.micro", "cache.t3.small", "cache.t3.medium",
      "cache.m5.large", "cache.m5.xlarge", "cache.m5.2xlarge",
      "cache.r5.large", "cache.r5.xlarge", "cache.r5.2xlarge"
    ], var.redis_node_type)
    error_message = "Redis node type must be a valid ElastiCache node type."
  }
}

variable "redis_num_cache_nodes" {
  description = "Number of cache nodes in the Redis cluster"
  type        = number
  default     = 1
  validation {
    condition     = var.redis_num_cache_nodes >= 1 && var.redis_num_cache_nodes <= 6
    error_message = "Number of cache nodes must be between 1 and 6."
  }
}

variable "redis_backup_window" {
  description = "Redis backup window (UTC)"
  type        = string
  default     = "05:00-06:00"
}

variable "redis_maintenance_window" {
  description = "Redis maintenance window (UTC)"
  type        = string
  default     = "sun:06:00-sun:07:00"
}

# ECS Configuration
variable "cpu" {
  description = "CPU units for ECS task (1024 = 1 vCPU)"
  type        = number
  default     = 1024
  validation {
    condition = contains([
      256, 512, 1024, 2048, 4096, 8192, 16384
    ], var.cpu)
    error_message = "CPU must be a valid Fargate CPU value."
  }
}

variable "memory" {
  description = "Memory (MB) for ECS task"
  type        = number
  default     = 2048
  validation {
    condition = var.memory >= 512 && var.memory <= 30720
    error_message = "Memory must be between 512 and 30720 MB."
  }
}

variable "desired_count" {
  description = "Desired number of ECS tasks"
  type        = number
  default     = 2
  validation {
    condition     = var.desired_count >= 1 && var.desired_count <= 100
    error_message = "Desired count must be between 1 and 100."
  }
}

variable "min_capacity" {
  description = "Minimum number of ECS tasks for auto scaling"
  type        = number
  default     = 1
}

variable "max_capacity" {
  description = "Maximum number of ECS tasks for auto scaling"
  type        = number
  default     = 10
}

variable "cpu_target_value" {
  description = "Target CPU utilization percentage for auto scaling"
  type        = number
  default     = 70
  validation {
    condition     = var.cpu_target_value >= 10 && var.cpu_target_value <= 90
    error_message = "CPU target value must be between 10 and 90 percent."
  }
}

variable "memory_target_value" {
  description = "Target memory utilization percentage for auto scaling"
  type        = number
  default     = 80
  validation {
    condition     = var.memory_target_value >= 10 && var.memory_target_value <= 90
    error_message = "Memory target value must be between 10 and 90 percent."
  }
}

variable "container_image_tag" {
  description = "Container image tag to deploy"
  type        = string
  default     = "latest"
}

# Queue Worker Configuration
variable "enable_separate_queue_workers" {
  description = "Enable separate ECS service for queue workers"
  type        = bool
  default     = false
}

variable "queue_worker_cpu" {
  description = "CPU units for queue worker tasks"
  type        = number
  default     = 512
}

variable "queue_worker_memory" {
  description = "Memory (MB) for queue worker tasks"
  type        = number
  default     = 1024
}

variable "queue_worker_desired_count" {
  description = "Desired number of queue worker tasks"
  type        = number
  default     = 1
}

variable "queue_worker_min_capacity" {
  description = "Minimum number of queue worker tasks"
  type        = number
  default     = 1
}

variable "queue_worker_max_capacity" {
  description = "Maximum number of queue worker tasks"
  type        = number
  default     = 5
}

variable "queue_concurrency" {
  description = "Queue processing concurrency"
  type        = number
  default     = 5
  validation {
    condition     = var.queue_concurrency >= 1 && var.queue_concurrency <= 50
    error_message = "Queue concurrency must be between 1 and 50."
  }
}

variable "queue_worker_concurrency" {
  description = "Queue worker processing concurrency"
  type        = number
  default     = 10
}

# Application Configuration
variable "log_level" {
  description = "Application log level"
  type        = string
  default     = "info"
  validation {
    condition     = contains(["error", "warn", "info", "debug"], var.log_level)
    error_message = "Log level must be one of: error, warn, info, debug."
  }
}

variable "log_retention_days" {
  description = "CloudWatch logs retention period (days)"
  type        = number
  default     = 30
  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653
    ], var.log_retention_days)
    error_message = "Log retention days must be a valid CloudWatch retention period."
  }
}

variable "default_ai_model" {
  description = "Default AI model for content generation"
  type        = string
  default     = "gpt-4"
  validation {
    condition = contains([
      "gpt-3.5-turbo", "gpt-4", "gpt-4-turbo", "claude-3-sonnet", "claude-3-haiku"
    ], var.default_ai_model)
    error_message = "AI model must be a supported model."
  }
}

# ALB Configuration
variable "enable_alb_access_logs" {
  description = "Enable ALB access logs"
  type        = bool
  default     = false
}

variable "alb_access_logs_bucket" {
  description = "S3 bucket for ALB access logs"
  type        = string
  default     = ""
}

variable "enable_bull_board_access" {
  description = "Enable external access to Bull Board monitoring"
  type        = bool
  default     = false
}

# S3 Configuration
variable "enable_cloudfront" {
  description = "Enable CloudFront CDN for S3 content"
  type        = bool
  default     = false
}

variable "enable_s3_notifications" {
  description = "Enable S3 event notifications"
  type        = bool
  default     = false
}

# Email Configuration
variable "ses_from_email" {
  description = "Email address for SES sending (if using AWS SES)"
  type        = string
  default     = ""
}

# Deployment Configuration
variable "enable_blue_green_deployments" {
  description = "Enable CodeDeploy blue/green deployments"
  type        = bool
  default     = false
}

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    Project   = "WebApp"
    Owner     = "DevOps"
    CreatedBy = "Terraform"
  }
}

# Additional variables required by CircleCI pipeline
variable "owner" {
  description = "Owner of the infrastructure"
  type        = string
  default     = "DevOps"
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "Engineering"
}
