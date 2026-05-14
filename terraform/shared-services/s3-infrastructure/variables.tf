# Variables for Shared S3 Infrastructure Module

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

# General Configuration
variable "enable_versioning" {
  description = "Enable S3 bucket versioning"
  type        = bool
  default     = true
}

variable "encryption_type" {
  description = "Encryption type for S3 buckets"
  type        = string
  default     = "AES256"
  validation {
    condition     = contains(["AES256", "KMS"], var.encryption_type)
    error_message = "Encryption type must be either AES256 or KMS."
  }
}

variable "kms_key_id" {
  description = "KMS key ID for bucket encryption (required if encryption_type is KMS)"
  type        = string
  default     = null
}

# Logging Bucket Configuration
variable "alb_logs_retention_days" {
  description = "Number of days to retain ALB access logs"
  type        = number
  default     = 90
  validation {
    condition     = var.alb_logs_retention_days >= 1 && var.alb_logs_retention_days <= 3653
    error_message = "ALB logs retention days must be between 1 and 3653."
  }
}

variable "cloudtrail_logs_retention_days" {
  description = "Number of days to retain CloudTrail logs"
  type        = number
  default     = 365
  validation {
    condition     = var.cloudtrail_logs_retention_days >= 1 && var.cloudtrail_logs_retention_days <= 3653
    error_message = "CloudTrail logs retention days must be between 1 and 3653."
  }
}

variable "application_logs_retention_days" {
  description = "Number of days to retain application logs"
  type        = number
  default     = 180
  validation {
    condition     = var.application_logs_retention_days >= 1 && var.application_logs_retention_days <= 3653
    error_message = "Application logs retention days must be between 1 and 3653."
  }
}

variable "logs_ia_transition_days" {
  description = "Number of days before transitioning logs to IA storage"
  type        = number
  default     = 30
  validation {
    condition     = var.logs_ia_transition_days >= 1 && var.logs_ia_transition_days <= 365
    error_message = "IA transition days must be between 1 and 365."
  }
}

variable "logs_glacier_transition_days" {
  description = "Number of days before transitioning logs to Glacier"
  type        = number
  default     = 90
  validation {
    condition     = var.logs_glacier_transition_days >= 1 && var.logs_glacier_transition_days <= 365
    error_message = "Glacier transition days must be between 1 and 365."
  }
}

# Backup Bucket Configuration
variable "enable_mfa_delete" {
  description = "Enable MFA delete for production backup bucket"
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Number of days to retain database backups"
  type        = number
  default     = 2555 # ~7 years for compliance
  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 3653
    error_message = "Backup retention days must be between 1 and 3653."
  }
}

variable "application_backup_retention_days" {
  description = "Number of days to retain application backups"
  type        = number
  default     = 90
  validation {
    condition     = var.application_backup_retention_days >= 1 && var.application_backup_retention_days <= 365
    error_message = "Application backup retention days must be between 1 and 365."
  }
}

variable "backup_ia_transition_days" {
  description = "Number of days before transitioning backups to IA storage"
  type        = number
  default     = 30
  validation {
    condition     = var.backup_ia_transition_days >= 1 && var.backup_ia_transition_days <= 365
    error_message = "Backup IA transition days must be between 1 and 365."
  }
}

variable "backup_glacier_transition_days" {
  description = "Number of days before transitioning backups to Glacier"
  type        = number
  default     = 90
  validation {
    condition     = var.backup_glacier_transition_days >= 30 && var.backup_glacier_transition_days <= 365
    error_message = "Backup Glacier transition days must be between 30 and 365."
  }
}

variable "backup_deep_archive_transition_days" {
  description = "Number of days before transitioning backups to Deep Archive"
  type        = number
  default     = 180
  validation {
    condition     = var.backup_deep_archive_transition_days >= 90 && var.backup_deep_archive_transition_days <= 730
    error_message = "Backup Deep Archive transition days must be between 90 and 730."
  }
}

# Static Assets Configuration
variable "enable_static_assets_bucket" {
  description = "Enable static assets bucket creation"
  type        = bool
  default     = true
}

variable "allow_public_static_assets" {
  description = "Allow public read access to static assets bucket"
  type        = bool
  default     = false
}

variable "enable_cloudfront" {
  description = "Enable CloudFront integration for static assets"
  type        = bool
  default     = true
}

# Temporary Uploads Configuration
variable "enable_temp_uploads_bucket" {
  description = "Enable temporary uploads bucket creation"
  type        = bool
  default     = true
}

variable "temp_files_retention_days" {
  description = "Number of days to retain temporary files"
  type        = number
  default     = 7
  validation {
    condition     = var.temp_files_retention_days >= 1 && var.temp_files_retention_days <= 30
    error_message = "Temp files retention days must be between 1 and 30."
  }
}

# Cross-Region Replication
variable "enable_cross_region_replication" {
  description = "Enable cross-region replication for critical buckets (prod only)"
  type        = bool
  default     = false
}

variable "replica_region" {
  description = "AWS region for cross-region replication"
  type        = string
  default     = "us-west-2"
}

# S3 Event Notifications
variable "enable_s3_notifications" {
  description = "Enable S3 event notifications"
  type        = bool
  default     = false
}

variable "lambda_processors" {
  description = "Lambda functions to trigger on S3 events"
  type = list(object({
    arn    = string
    prefix = string
    suffix = string
  }))
  default = []
}

variable "sqs_processors" {
  description = "SQS queues to send S3 events to"
  type = list(object({
    arn = string
  }))
  default = []
}

# Cost Optimization
variable "enable_intelligent_tiering" {
  description = "Enable S3 Intelligent Tiering for automatic cost optimization"
  type        = bool
  default     = true
}

variable "enable_request_payer" {
  description = "Enable requester pays for data transfer costs"
  type        = bool
  default     = false
}

# Monitoring and Logging
variable "enable_access_logging" {
  description = "Enable S3 access logging"
  type        = bool
  default     = true
}

variable "access_log_target_prefix" {
  description = "Prefix for S3 access logs"
  type        = string
  default     = "access-logs/"
}

# Security
variable "enable_object_lock" {
  description = "Enable S3 Object Lock for compliance (irreversible)"
  type        = bool
  default     = false
}

variable "object_lock_retention_days" {
  description = "Default retention period for object lock in days"
  type        = number
  default     = 365
  validation {
    condition     = var.object_lock_retention_days >= 1 && var.object_lock_retention_days <= 36500
    error_message = "Object lock retention days must be between 1 and 36500."
  }
}

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
