# Variables for Application-Specific Security Module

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

variable "application_name" {
  description = "Name of the application (e.g., user-service, order-service)"
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.application_name))
    error_message = "Application name must start with a letter, contain only lowercase letters, numbers, and hyphens, and end with a letter or number."
  }
}

# KMS Configuration
variable "create_database_kms_key" {
  description = "Create a dedicated KMS key for database encryption"
  type        = bool
  default     = true
}

variable "create_secrets_kms_key" {
  description = "Create a dedicated KMS key for secrets encryption"
  type        = bool
  default     = true
}

variable "kms_key_deletion_window" {
  description = "The waiting period, specified in number of days, before the KMS key is deleted"
  type        = number
  default     = 30
  validation {
    condition     = var.kms_key_deletion_window >= 7 && var.kms_key_deletion_window <= 30
    error_message = "KMS key deletion window must be between 7 and 30 days."
  }
}

variable "enable_kms_key_rotation" {
  description = "Enable automatic KMS key rotation"
  type        = bool
  default     = true
}

variable "shared_kms_key_arn" {
  description = "ARN of the shared KMS key (from shared security services)"
  type        = string
}

variable "application_role_arns" {
  description = "List of IAM role ARNs that should have access to the application KMS keys"
  type        = list(string)
  default     = []
}

# Parameter Store Configuration
variable "application_parameters" {
  description = "Application-specific parameters to store in Parameter Store"
  type = map(object({
    type  = string
    value = string
  }))
  default = {}
  validation {
    condition = alltrue([
      for param in values(var.application_parameters) : contains(["String", "StringList", "SecureString"], param.type)
    ])
    error_message = "Parameter type must be String, StringList, or SecureString."
  }
}

# Secrets Manager Configuration
variable "application_secret_names" {
  description = "List of application-specific secret names to create in Secrets Manager"
  type        = list(string)
  default     = []
}

# Database Credentials Configuration
variable "create_database_credentials_secret" {
  description = "Create a database credentials secret for this application"
  type        = bool
  default     = false
}

variable "generate_database_password" {
  description = "Generate a random password for the database credentials"
  type        = bool
  default     = true
}

variable "database_username" {
  description = "Database username for the credentials secret"
  type        = string
  default     = "app_user"
}

variable "database_engine" {
  description = "Database engine type (postgres, mysql, etc.)"
  type        = string
  default     = "postgres"
  validation {
    condition     = contains(["postgres", "mysql", "mariadb", "oracle", "sqlserver"], var.database_engine)
    error_message = "Database engine must be one of: postgres, mysql, mariadb, oracle, sqlserver."
  }
}

variable "database_host" {
  description = "Database host/endpoint for the credentials secret"
  type        = string
  default     = ""
}

variable "database_port" {
  description = "Database port for the credentials secret"
  type        = number
  default     = 5432
  validation {
    condition     = var.database_port >= 1024 && var.database_port <= 65535
    error_message = "Database port must be between 1024 and 65535."
  }
}

variable "database_name" {
  description = "Database name for the credentials secret"
  type        = string
  default     = ""
}

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}