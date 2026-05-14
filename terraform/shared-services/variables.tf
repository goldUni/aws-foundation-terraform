# Core Variables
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
  default     = "us-east-1"
}

variable "terraform_state_bucket" {
  description = "S3 bucket name for Terraform state"
  type        = string
}

# Resource ownership
variable "owner" {
  description = "Owner of the resources"
  type        = string
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
}

# ECS Cluster Variables
variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights for the ECS cluster"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 7
}

variable "enable_fargate_spot" {
  description = "Enable Fargate Spot capacity provider for cost optimization"
  type        = bool
  default     = true
}

variable "fargate_weight" {
  description = "Weight for Fargate capacity provider in default strategy"
  type        = number
  default     = 4
}

variable "fargate_spot_weight" {
  description = "Weight for Fargate Spot capacity provider in default strategy"
  type        = number
  default     = 1
}

variable "enable_service_discovery" {
  description = "Enable AWS Cloud Map service discovery namespace"
  type        = bool
  default     = true
}

variable "enable_cluster_alarms" {
  description = "Enable CloudWatch alarms for cluster monitoring"
  type        = bool
  default     = true
}

variable "cpu_alarm_threshold" {
  description = "CPU utilization threshold for cluster alarm (percentage)"
  type        = number
  default     = 80
}

variable "memory_alarm_threshold" {
  description = "Memory utilization threshold for cluster alarm (percentage)"
  type        = number
  default     = 80
}

variable "alarm_sns_topic_arn" {
  description = "SNS topic ARN for sending alarm notifications"
  type        = string
  default     = ""
}

# ECR Variables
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
}

variable "scan_on_push" {
  description = "Enable vulnerability scanning on image push"
  type        = bool
  default     = true
}

variable "encryption_type" {
  description = "Encryption type for repositories"
  type        = string
  default     = "AES256"
}

variable "kms_key_id" {
  description = "KMS key ID for repository encryption"
  type        = string
  default     = null
}

variable "production_image_count" {
  description = "Number of production images to keep"
  type        = number
  default     = 10
}

variable "staging_image_count" {
  description = "Number of staging images to keep"
  type        = number
  default     = 5
}

variable "development_image_count" {
  description = "Number of development images to keep"
  type        = number
  default     = 3
}

variable "untagged_image_days" {
  description = "Number of days to keep untagged images"
  type        = number
  default     = 1
}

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

variable "enable_ecr_logging" {
  description = "Enable CloudWatch logging for ECR events"
  type        = bool
  default     = true
}

# Monitoring Variables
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

variable "enable_rds_monitoring" {
  description = "Enable RDS monitoring widgets in dashboard"
  type        = bool
  default     = false
}

variable "rds_instance_identifier" {
  description = "RDS instance identifier for monitoring"
  type        = string
  default     = ""
}

variable "log_groups" {
  description = "List of log groups to create for centralized logging"
  type        = list(string)
  default     = ["applications", "infrastructure", "security", "access-logs"]
}

variable "enable_error_monitoring" {
  description = "Enable error rate monitoring and alerting"
  type        = bool
  default     = true
}

variable "error_rate_threshold" {
  description = "Error count threshold for alerting"
  type        = number
  default     = 10
}

variable "health_check_urls" {
  description = "List of application URLs to monitor for health checks"
  type        = list(string)
  default     = []
}

variable "enable_aws_config" {
  description = "Enable AWS Config for compliance monitoring"
  type        = bool
  default     = false
}

variable "enable_cost_monitoring" {
  description = "Enable cost monitoring and budgets"
  type        = bool
  default     = true
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit in USD"
  type        = number
  default     = 100
}

variable "budget_alert_threshold" {
  description = "Budget alert threshold as percentage"
  type        = number
  default     = 80
}

variable "response_time_threshold" {
  description = "Response time threshold in milliseconds"
  type        = number
  default     = 1000
}

variable "enable_security_monitoring" {
  description = "Enable security-related monitoring and alerting"
  type        = bool
  default     = true
}

variable "failed_login_threshold" {
  description = "Number of failed logins before alerting"
  type        = number
  default     = 5
}

# S3 Infrastructure Variables
variable "enable_versioning" {
  description = "Enable S3 bucket versioning"
  type        = bool
  default     = true
}

variable "alb_logs_retention_days" {
  description = "Number of days to retain ALB access logs"
  type        = number
  default     = 90
}

variable "cloudtrail_logs_retention_days" {
  description = "Number of days to retain CloudTrail logs"
  type        = number
  default     = 365
}

variable "application_logs_retention_days" {
  description = "Number of days to retain application logs"
  type        = number
  default     = 180
}

variable "logs_ia_transition_days" {
  description = "Number of days before transitioning logs to IA storage"
  type        = number
  default     = 30
}

variable "logs_glacier_transition_days" {
  description = "Number of days before transitioning logs to Glacier"
  type        = number
  default     = 90
}

variable "enable_mfa_delete" {
  description = "Enable MFA delete for production backup bucket"
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Number of days to retain database backups"
  type        = number
  default     = 2555
}

variable "application_backup_retention_days" {
  description = "Number of days to retain application backups"
  type        = number
  default     = 90
}

variable "backup_ia_transition_days" {
  description = "Number of days before transitioning backups to IA storage"
  type        = number
  default     = 30
}

variable "backup_glacier_transition_days" {
  description = "Number of days before transitioning backups to Glacier"
  type        = number
  default     = 90
}

variable "backup_deep_archive_transition_days" {
  description = "Number of days before transitioning backups to Deep Archive"
  type        = number
  default     = 180
}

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

variable "enable_temp_uploads_bucket" {
  description = "Enable temporary uploads bucket creation"
  type        = bool
  default     = true
}

variable "temp_files_retention_days" {
  description = "Number of days to retain temporary files"
  type        = number
  default     = 7
}

variable "enable_cross_region_replication" {
  description = "Enable cross-region replication for critical buckets"
  type        = bool
  default     = false
}

variable "replica_region" {
  description = "AWS region for cross-region replication"
  type        = string
  default     = "us-west-2"
}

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

variable "enable_object_lock" {
  description = "Enable S3 Object Lock for compliance"
  type        = bool
  default     = false
}

variable "object_lock_retention_days" {
  description = "Default retention period for object lock in days"
  type        = number
  default     = 365
}

# Security Services Variables
variable "kms_key_deletion_window" {
  description = "The waiting period before the KMS key is deleted"
  type        = number
  default     = 30
}

variable "enable_kms_key_rotation" {
  description = "Enable automatic KMS key rotation"
  type        = bool
  default     = true
}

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

variable "enable_waf" {
  description = "Enable AWS WAF Web ACL"
  type        = bool
  default     = true
}

variable "waf_rate_limit" {
  description = "Rate limit for WAF"
  type        = number
  default     = 2000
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
}

variable "shared_parameters" {
  description = "Shared parameters to store in Parameter Store"
  type = map(object({
    type  = string
    value = string
  }))
  default = {
    api_version = {
      type  = "String"
      value = "v1"
    }
    cors_allowed_origins = {
      type  = "StringList"
      value = "https://*.example.com,https://example.com"
    }
  }
}

variable "shared_secret_names" {
  description = "List of shared secret names to create in Secrets Manager"
  type        = list(string)
  default     = ["external-api-keys", "monitoring-credentials", "certificate-private-keys"]
}

variable "enable_guardduty" {
  description = "Enable GuardDuty threat detection"
  type        = bool
  default     = true
}

variable "guardduty_finding_frequency" {
  description = "GuardDuty finding publishing frequency"
  type        = string
  default     = "SIX_HOURS"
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

# Internal Certificate Variables
variable "create_internal_certificate" {
  description = "Create internal self-signed certificate for internal.example.com"
  type        = bool
  default     = true
}

variable "internal_domain_name" {
  description = "Domain name for the internal certificate"
  type        = string
  default     = "internal.example.com"
}

variable "internal_certificate_validity_hours" {
  description = "Validity period for internal certificate in hours"
  type        = number
  default     = 8760  # 1 year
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

# Tagging
variable "tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}
