variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "circleci_organization_id" {
  description = "CircleCI Organization ID (UUID format). If use_existing_oidc_provider is true, this can be auto-detected from existing provider."
  type        = string
  default     = ""
  validation {
    condition     = var.circleci_organization_id == "" || can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.circleci_organization_id))
    error_message = "CircleCI Organization ID must be a valid UUID or empty string."
  }
}

variable "use_existing_oidc_provider" {
  description = "Use existing CircleCI OIDC provider instead of creating a new one"
  type        = bool
  default     = true
}

variable "existing_oidc_provider_arn" {
  description = "ARN of existing CircleCI OIDC provider. If empty, will auto-detect the first CircleCI provider found."
  type        = string
  default     = ""
  validation {
    condition     = var.existing_oidc_provider_arn == "" || can(regex("^arn:aws:iam::[0-9]+:oidc-provider/oidc\\.circleci\\.com/org/[0-9a-f-]+$", var.existing_oidc_provider_arn))
    error_message = "Existing OIDC provider ARN must be a valid CircleCI OIDC provider ARN or empty string."
  }
}

variable "circleci_project_id" {
  description = "CircleCI Project ID (UUID format)"
  type        = string
  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.circleci_project_id))
    error_message = "CircleCI Project ID must be a valid UUID."
  }
}

variable "terraform_state_bucket" {
  description = "S3 bucket name for Terraform state storage"
  type        = string
}

variable "terraform_lock_table" {
  description = "DynamoDB table name for Terraform state locking"
  type        = string
}

variable "environments" {
  description = "Configuration for each environment"
  type = map(object({
    max_session_duration     = number
    custom_policy_statements = list(any)
    tags                     = map(string)
  }))
  default = {
    dev = {
      max_session_duration     = 3600 # 1 hour
      custom_policy_statements = []
      tags = {
        Environment = "dev"
        Criticality = "low"
      }
    }
    staging = {
      max_session_duration     = 3600 # 1 hour
      custom_policy_statements = []
      tags = {
        Environment = "staging"
        Criticality = "medium"
      }
    }
    prod = {
      max_session_duration     = 3600 # 1 hour (minimum allowed by AWS)
      custom_policy_statements = []
      tags = {
        Environment    = "prod"
        Criticality    = "high"
        BackupRequired = "true"
      }
    }
  }
}

variable "environment_conditions" {
  description = "Additional OIDC conditions for each environment"
  type        = map(map(string))
  default = {
    dev     = {}
    staging = {}
    prod = {
      # Production requires main branch only
    }
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention period in days"
  type        = number
  default     = 30
  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653
    ], var.log_retention_days)
    error_message = "Log retention days must be a valid CloudWatch retention period."
  }
}

variable "enable_cloudtrail_integration" {
  description = "Enable CloudTrail integration for OIDC authentication logging"
  type        = bool
  default     = true
}

variable "allowed_ip_ranges" {
  description = "IP ranges allowed to assume roles (optional security layer)"
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for cidr in var.allowed_ip_ranges : can(cidrhost(cidr, 0))
    ])
    error_message = "All IP ranges must be valid CIDR blocks."
  }
}

variable "require_mfa_for_prod" {
  description = "Require MFA for production environment role assumption"
  type        = bool
  default     = false # CircleCI OIDC doesn't support MFA, but can be enabled for manual access
}

variable "session_name_prefix" {
  description = "Prefix for role session names"
  type        = string
  default     = "CircleCI"
  validation {
    condition     = length(var.session_name_prefix) <= 20
    error_message = "Session name prefix must be 20 characters or less."
  }
}

variable "custom_trust_policy_conditions" {
  description = "Additional conditions for the trust policy"
  type        = map(any)
  default     = {}
}

variable "enable_cross_account_access" {
  description = "Enable cross-account access for the OIDC roles"
  type        = bool
  default     = false
}

variable "trusted_account_ids" {
  description = "List of AWS account IDs that can assume these roles (if cross-account access is enabled)"
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for account_id in var.trusted_account_ids : can(regex("^[0-9]{12}$", account_id))
    ])
    error_message = "Account IDs must be 12-digit numbers."
  }
}

variable "tags" {
  description = "Tags to apply to all OIDC resources"
  type        = map(string)
  default     = {}
}