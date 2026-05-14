# Variables for Shared ECR Registry Module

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

# Repository Configuration
variable "application_repositories" {
  description = "List of application names to create ECR repositories for"
  type        = list(string)
  default     = []
}

variable "base_image_repositories" {
  description = "List of base image repositories to create"
  type        = list(string)
  default     = ["nodejs", "python", "nginx", "alpine"]
}

variable "image_tag_mutability" {
  description = "Image tag mutability setting for repositories"
  type        = string
  default     = "MUTABLE"
  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.image_tag_mutability)
    error_message = "Image tag mutability must be either MUTABLE or IMMUTABLE."
  }
}

variable "scan_on_push" {
  description = "Enable vulnerability scanning on image push"
  type        = bool
  default     = true
}

# Encryption Configuration
variable "encryption_type" {
  description = "Encryption type for ECR repositories"
  type        = string
  default     = "AES256"
  validation {
    condition     = contains(["AES256", "KMS"], var.encryption_type)
    error_message = "Encryption type must be either AES256 or KMS."
  }
}

variable "kms_key_id" {
  description = "KMS key ID for repository encryption (required if encryption_type is KMS)"
  type        = string
  default     = null
}

# Lifecycle Policy Configuration
variable "production_image_count" {
  description = "Number of production images to keep"
  type        = number
  default     = 10
  validation {
    condition     = var.production_image_count >= 1 && var.production_image_count <= 100
    error_message = "Production image count must be between 1 and 100."
  }
}

variable "staging_image_count" {
  description = "Number of staging images to keep"
  type        = number
  default     = 5
  validation {
    condition     = var.staging_image_count >= 1 && var.staging_image_count <= 50
    error_message = "Staging image count must be between 1 and 50."
  }
}

variable "development_image_count" {
  description = "Number of development images to keep"
  type        = number
  default     = 3
  validation {
    condition     = var.development_image_count >= 1 && var.development_image_count <= 20
    error_message = "Development image count must be between 1 and 20."
  }
}

variable "untagged_image_days" {
  description = "Number of days to keep untagged images"
  type        = number
  default     = 1
  validation {
    condition     = var.untagged_image_days >= 1 && var.untagged_image_days <= 30
    error_message = "Untagged image days must be between 1 and 30."
  }
}

# Cross-Account Access
variable "enable_cross_account_access" {
  description = "Enable cross-account access to ECR repositories"
  type        = bool
  default     = false
}

variable "cross_account_arns" {
  description = "List of AWS account ARNs allowed to pull images"
  type        = list(string)
  default     = []
}

# IAM Role Configuration
variable "create_ecr_operations_role" {
  description = "Create IAM role for ECR operations (CI/CD)"
  type        = bool
  default     = true
}

variable "ecr_operations_role_arns" {
  description = "List of ARNs allowed to assume the ECR operations role"
  type        = list(string)
  default     = []
}

# Logging Configuration
variable "enable_ecr_logging" {
  description = "Enable CloudWatch logging for ECR events"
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

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
