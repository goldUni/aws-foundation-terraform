# Variables for Shared ECS Cluster Module

variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where ECS cluster will be deployed"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for ECS services"
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security group IDs for ECS tasks"
  type        = list(string)
  default     = []
}

# ECS Cluster Configuration
variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights for the ECS cluster"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 7
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.log_retention_days)
    error_message = "Log retention days must be a valid CloudWatch retention period."
  }
}

# Capacity Provider Configuration
variable "enable_fargate_spot" {
  description = "Enable Fargate Spot capacity provider for cost optimization"
  type        = bool
  default     = true
}

variable "fargate_weight" {
  description = "Weight for Fargate capacity provider in default strategy"
  type        = number
  default     = 1
  validation {
    condition     = var.fargate_weight >= 0 && var.fargate_weight <= 1000
    error_message = "Fargate weight must be between 0 and 1000."
  }
}

variable "fargate_spot_weight" {
  description = "Weight for Fargate Spot capacity provider in default strategy"
  type        = number
  default     = 4
  validation {
    condition     = var.fargate_spot_weight >= 0 && var.fargate_spot_weight <= 1000
    error_message = "Fargate Spot weight must be between 0 and 1000."
  }
}

# Service Discovery
variable "enable_service_discovery" {
  description = "Enable AWS Cloud Map service discovery namespace"
  type        = bool
  default     = true
}

# Monitoring and Alarms
variable "enable_cluster_alarms" {
  description = "Enable CloudWatch alarms for cluster monitoring"
  type        = bool
  default     = true
}

variable "cpu_alarm_threshold" {
  description = "CPU utilization threshold for cluster alarm (percentage)"
  type        = number
  default     = 80
  validation {
    condition     = var.cpu_alarm_threshold >= 0 && var.cpu_alarm_threshold <= 100
    error_message = "CPU alarm threshold must be between 0 and 100."
  }
}

variable "memory_alarm_threshold" {
  description = "Memory utilization threshold for cluster alarm (percentage)"
  type        = number
  default     = 80
  validation {
    condition     = var.memory_alarm_threshold >= 0 && var.memory_alarm_threshold <= 100
    error_message = "Memory alarm threshold must be between 0 and 100."
  }
}

variable "alarm_sns_topic_arn" {
  description = "SNS topic ARN for sending alarm notifications"
  type        = string
  default     = ""
}

# ENI Configuration
variable "enable_eni_warm_pools" {
  description = "Enable ENI warm pools for faster task startup"
  type        = bool
  default     = true
}

variable "eni_warm_pool_size" {
  description = "Number of ENIs to keep warm per subnet"
  type        = number
  default     = 2
  validation {
    condition     = var.eni_warm_pool_size >= 0 && var.eni_warm_pool_size <= 10
    error_message = "ENI warm pool size must be between 0 and 10."
  }
}

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
