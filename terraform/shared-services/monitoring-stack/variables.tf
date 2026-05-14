# Variables for Shared Monitoring Stack Module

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

# Alert Configuration
variable "critical_alert_emails" {
  description = "List of email addresses for critical alerts"
  type        = list(string)
  default     = []
}

variable "warning_alert_emails" {
  description = "List of email addresses for warning alerts"
  type        = list(string)
  default     = []
}

variable "slack_webhook_url" {
  description = "Slack webhook URL for critical alerts"
  type        = string
  default     = ""
  sensitive   = true
}

# CloudWatch Dashboard Configuration
variable "enable_rds_monitoring" {
  description = "Enable RDS monitoring widgets in dashboard"
  type        = bool
  default     = false
}

variable "rds_instance_identifier" {
  description = "RDS instance identifier for monitoring (if RDS monitoring is enabled)"
  type        = string
  default     = ""
}

# Log Configuration
variable "log_groups" {
  description = "List of log groups to create for centralized logging"
  type        = list(string)
  default     = [
    "applications",
    "infrastructure",
    "security",
    "access-logs"
  ]
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 14
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.log_retention_days)
    error_message = "Log retention days must be a valid CloudWatch retention period."
  }
}

# Error Monitoring
variable "enable_error_monitoring" {
  description = "Enable error rate monitoring and alerting"
  type        = bool
  default     = true
}

variable "error_rate_threshold" {
  description = "Error count threshold for alerting (errors per 5-minute period)"
  type        = number
  default     = 10
  validation {
    condition     = var.error_rate_threshold >= 1 && var.error_rate_threshold <= 1000
    error_message = "Error rate threshold must be between 1 and 1000."
  }
}

# Health Checks
variable "health_check_urls" {
  description = "List of application URLs to monitor for health checks"
  type        = list(string)
  default     = []
}

# AWS Config
variable "enable_aws_config" {
  description = "Enable AWS Config for compliance monitoring"
  type        = bool
  default     = false
}

# Cost Monitoring
variable "enable_cost_monitoring" {
  description = "Enable cost monitoring and budgets"
  type        = bool
  default     = true
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit in USD"
  type        = number
  default     = 100
  validation {
    condition     = var.monthly_budget_limit > 0
    error_message = "Monthly budget limit must be greater than 0."
  }
}

variable "budget_alert_threshold" {
  description = "Budget alert threshold as percentage (e.g., 80 for 80%)"
  type        = number
  default     = 80
  validation {
    condition     = var.budget_alert_threshold >= 1 && var.budget_alert_threshold <= 100
    error_message = "Budget alert threshold must be between 1 and 100."
  }
}

# Performance Monitoring
variable "cpu_alarm_threshold" {
  description = "CPU utilization threshold for alarms (percentage)"
  type        = number
  default     = 80
  validation {
    condition     = var.cpu_alarm_threshold >= 0 && var.cpu_alarm_threshold <= 100
    error_message = "CPU alarm threshold must be between 0 and 100."
  }
}

variable "memory_alarm_threshold" {
  description = "Memory utilization threshold for alarms (percentage)"
  type        = number
  default     = 80
  validation {
    condition     = var.memory_alarm_threshold >= 0 && var.memory_alarm_threshold <= 100
    error_message = "Memory alarm threshold must be between 0 and 100."
  }
}

variable "response_time_threshold" {
  description = "Response time threshold in milliseconds"
  type        = number
  default     = 1000
  validation {
    condition     = var.response_time_threshold >= 100 && var.response_time_threshold <= 30000
    error_message = "Response time threshold must be between 100 and 30000 milliseconds."
  }
}

# Security Monitoring
variable "enable_security_monitoring" {
  description = "Enable security-related monitoring and alerting"
  type        = bool
  default     = true
}

variable "failed_login_threshold" {
  description = "Number of failed logins before alerting"
  type        = number
  default     = 5
  validation {
    condition     = var.failed_login_threshold >= 1 && var.failed_login_threshold <= 100
    error_message = "Failed login threshold must be between 1 and 100."
  }
}

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
