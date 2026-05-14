# Variables for Shared Security Services Module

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

# KMS Configuration (Shared Keys Only)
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

# ACM Certificate Configuration
variable "create_wildcard_certificate" {
  description = "Create a wildcard ACM certificate"
  type        = bool
  default     = false
}

variable "domain_name" {
  description = "Primary domain name for the certificate"
  type        = string
  default     = ""
}

variable "certificate_alternative_names" {
  description = "Alternative names to include in the certificate"
  type        = list(string)
  default     = []
}

variable "route53_zone_id" {
  description = "Route53 hosted zone ID for certificate validation"
  type        = string
  default     = ""
}

# Multiple Domain Certificates Support
variable "domain_certificates" {
  description = "Map of domain certificates to create"
  type = map(object({
    domain_name               = string
    subject_alternative_names = optional(list(string), [])
    create_wildcard          = optional(bool, true)
  }))
  default = {}
}

# WAF Configuration
variable "enable_waf" {
  description = "Enable AWS WAF Web ACL"
  type        = bool
  default     = true
}

variable "waf_rate_limit" {
  description = "Rate limit for WAF (requests per 5-minute period)"
  type        = number
  default     = 2000
  validation {
    condition     = var.waf_rate_limit >= 100 && var.waf_rate_limit <= 20000000
    error_message = "WAF rate limit must be between 100 and 20000000."
  }
}

variable "enable_ip_reputation" {
  description = "Enable IP reputation filtering in WAF"
  type        = bool
  default     = true
}

variable "blocked_ip_addresses" {
  description = "List of IP addresses/CIDR blocks to block"
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for ip in var.blocked_ip_addresses : can(cidrhost(ip, 0))
    ])
    error_message = "All IP addresses must be valid CIDR blocks."
  }
}

variable "enable_waf_logging" {
  description = "Enable WAF access logging to CloudWatch"
  type        = bool
  default     = true
}

variable "waf_log_retention_days" {
  description = "Number of days to retain WAF logs"
  type        = number
  default     = 90
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.waf_log_retention_days)
    error_message = "WAF log retention days must be a valid CloudWatch log retention period."
  }
}

# Parameter Store Configuration (Shared Parameters Only)
variable "shared_parameters" {
  description = "Shared parameters to store in Parameter Store (cross-application configs)"
  type = map(object({
    type  = string
    value = string
  }))
  default = {
    # Example shared parameters
    api_version = {
      type  = "String"
      value = "v1"
    }
    cors_allowed_origins = {
      type  = "StringList"
      value = "https://*.example.com,https://example.com"
    }
  }
  validation {
    condition = alltrue([
      for param in values(var.shared_parameters) : contains(["String", "StringList", "SecureString"], param.type)
    ])
    error_message = "Parameter type must be String, StringList, or SecureString."
  }
}

# Secrets Manager Configuration (Shared Secrets Only)
variable "shared_secret_names" {
  description = "List of shared secret names to create in Secrets Manager (cross-application secrets)"
  type        = list(string)
  default     = [
    # Examples of truly shared secrets
    "external-api-keys",
    "monitoring-credentials",
    "certificate-private-keys"
  ]
}

# GuardDuty Configuration
variable "enable_guardduty" {
  description = "Enable GuardDuty threat detection"
  type        = bool
  default     = true
}

variable "guardduty_finding_frequency" {
  description = "GuardDuty finding publishing frequency"
  type        = string
  default     = "SIX_HOURS"
  validation {
    condition     = contains(["FIFTEEN_MINUTES", "ONE_HOUR", "SIX_HOURS"], var.guardduty_finding_frequency)
    error_message = "GuardDuty finding frequency must be FIFTEEN_MINUTES, ONE_HOUR, or SIX_HOURS."
  }
}

variable "enable_guardduty_s3_protection" {
  description = "Enable GuardDuty S3 protection"
  type        = bool
  default     = true
}

variable "enable_guardduty_kubernetes_protection" {
  description = "Enable GuardDuty Kubernetes protection"
  type        = bool
  default     = true
}

variable "enable_guardduty_malware_protection" {
  description = "Enable GuardDuty malware protection"
  type        = bool
  default     = true
}

# Security Hub Configuration
variable "enable_security_hub" {
  description = "Enable AWS Security Hub"
  type        = bool
  default     = true
}

variable "enable_security_hub_default_standards" {
  description = "Enable default standards in Security Hub"
  type        = bool
  default     = true
}

variable "enable_cis_standard" {
  description = "Enable CIS AWS Foundations Benchmark"
  type        = bool
  default     = true
}

variable "enable_foundational_standard" {
  description = "Enable AWS Foundational Security Standard"
  type        = bool
  default     = true
}

# Internal Certificate Configuration
variable "create_internal_certificate" {
  description = "Create a self-signed certificate for internal services"
  type        = bool
  default     = true
}

variable "internal_domain_name" {
  description = "Internal domain name for self-signed certificate (e.g., internal.example.com)"
  type        = string
  default     = "internal.example.com"
}

variable "internal_certificate_validity_hours" {
  description = "Validity period for internal certificate in hours"
  type        = number
  default     = 8760  # 1 year
  validation {
    condition     = var.internal_certificate_validity_hours >= 24 && var.internal_certificate_validity_hours <= 87600
    error_message = "Certificate validity must be between 24 hours and 10 years."
  }
}

variable "use_private_ca" {
  description = "Use AWS Private CA instead of self-signed certificate"
  type        = bool
  default     = false
}

variable "create_internal_public_certificate" {
  description = "Create a public ACM certificate for internal subdomains"
  type        = bool
  default     = false
}

variable "internal_public_domain_name" {
  description = "Public domain name for internal certificate (e.g., internal.insposting.com)"
  type        = string
  default     = ""
}

variable "public_domain_zone_id" {
  description = "Route53 hosted zone ID for the public domain (for DNS validation)"
  type        = string
  default     = ""
}

# Tagging
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
