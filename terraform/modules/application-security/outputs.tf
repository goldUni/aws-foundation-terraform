# Outputs for Application-Specific Security Module

# KMS Keys
output "database_kms_key_id" {
  description = "ID of the application database encryption KMS key (if enabled)"
  value       = var.create_database_kms_key ? aws_kms_key.database[0].key_id : null
}

output "database_kms_key_arn" {
  description = "ARN of the application database encryption KMS key (if enabled)"
  value       = var.create_database_kms_key ? aws_kms_key.database[0].arn : null
}

output "database_kms_alias_name" {
  description = "Name of the application database KMS key alias (if enabled)"
  value       = var.create_database_kms_key ? aws_kms_alias.database[0].name : null
}

output "secrets_kms_key_id" {
  description = "ID of the application secrets encryption KMS key (if enabled)"
  value       = var.create_secrets_kms_key ? aws_kms_key.secrets[0].key_id : null
}

output "secrets_kms_key_arn" {
  description = "ARN of the application secrets encryption KMS key (if enabled)"
  value       = var.create_secrets_kms_key ? aws_kms_key.secrets[0].arn : null
}

output "secrets_kms_alias_name" {
  description = "Name of the application secrets KMS key alias (if enabled)"
  value       = var.create_secrets_kms_key ? aws_kms_alias.secrets[0].name : null
}

# Effective KMS Key IDs (either application-specific or shared)
output "effective_database_kms_key_id" {
  description = "Effective KMS key ID to use for database encryption"
  value       = var.create_database_kms_key ? aws_kms_key.database[0].key_id : split("/", var.shared_kms_key_arn)[1]
}

output "effective_database_kms_key_arn" {
  description = "Effective KMS key ARN to use for database encryption"
  value       = var.create_database_kms_key ? aws_kms_key.database[0].arn : var.shared_kms_key_arn
}

output "effective_secrets_kms_key_id" {
  description = "Effective KMS key ID to use for secrets encryption"
  value       = var.create_secrets_kms_key ? aws_kms_key.secrets[0].key_id : split("/", var.shared_kms_key_arn)[1]
}

output "effective_secrets_kms_key_arn" {
  description = "Effective KMS key ARN to use for secrets encryption"
  value       = var.create_secrets_kms_key ? aws_kms_key.secrets[0].arn : var.shared_kms_key_arn
}

# Parameter Store
output "parameter_store_parameters" {
  description = "Map of created Parameter Store parameters"
  value = {
    for key, param in aws_ssm_parameter.app_config : key => {
      name = param.name
      type = param.type
      arn  = param.arn
    }
  }
}

output "parameter_store_path_prefix" {
  description = "Parameter Store path prefix for this application"
  value       = "/${var.project_name}/${var.environment}/${var.application_name}/"
}

# Secrets Manager
output "secrets_manager_secrets" {
  description = "Map of created Secrets Manager secrets"
  value = {
    for key, secret in aws_secretsmanager_secret.app_secrets : key => {
      name = secret.name
      arn  = secret.arn
    }
  }
}

output "database_credentials_secret_arn" {
  description = "ARN of the database credentials secret (if enabled)"
  value       = var.create_database_credentials_secret ? aws_secretsmanager_secret.database_credentials[0].arn : null
}

output "database_credentials_secret_name" {
  description = "Name of the database credentials secret (if enabled)"
  value       = var.create_database_credentials_secret ? aws_secretsmanager_secret.database_credentials[0].name : null
}

output "secrets_manager_path_prefix" {
  description = "Secrets Manager path prefix for this application"
  value       = "${var.project_name}/${var.environment}/${var.application_name}/"
}

# IAM Policy
output "secrets_access_policy_arn" {
  description = "ARN of the IAM policy for accessing application secrets and parameters"
  value       = aws_iam_policy.app_secrets_access.arn
}

output "secrets_access_policy_name" {
  description = "Name of the IAM policy for accessing application secrets and parameters"
  value       = aws_iam_policy.app_secrets_access.name
}

# Application Integration Information
output "application_integration" {
  description = "Information for integrating security services with application resources"
  value = {
    encryption = {
      database_kms_key_id  = var.create_database_kms_key ? aws_kms_key.database[0].key_id : split("/", var.shared_kms_key_arn)[1]
      database_kms_key_arn = var.create_database_kms_key ? aws_kms_key.database[0].arn : var.shared_kms_key_arn
      secrets_kms_key_id   = var.create_secrets_kms_key ? aws_kms_key.secrets[0].key_id : split("/", var.shared_kms_key_arn)[1]
      secrets_kms_key_arn  = var.create_secrets_kms_key ? aws_kms_key.secrets[0].arn : var.shared_kms_key_arn
    }
    secrets_access = {
      policy_arn           = aws_iam_policy.app_secrets_access.arn
      parameter_path       = "/${var.project_name}/${var.environment}/${var.application_name}/"
      secrets_path         = "${var.project_name}/${var.environment}/${var.application_name}/"
      shared_parameter_path = "/${var.project_name}/${var.environment}/shared/"
      shared_secrets_path   = "${var.project_name}/${var.environment}/shared/"
    }
    database = {
      credentials_secret_arn = var.create_database_credentials_secret ? aws_secretsmanager_secret.database_credentials[0].arn : null
    }
  }
}

# Security Summary
output "security_summary" {
  description = "Summary of security services created for this application"
  value = {
    application_name = var.application_name
    kms_keys = {
      database_key_created = var.create_database_kms_key
      secrets_key_created  = var.create_secrets_kms_key
      key_rotation_enabled = var.enable_kms_key_rotation
    }
    secrets_management = {
      parameter_count           = length(var.application_parameters)
      secret_count             = length(var.application_secret_names)
      database_credentials     = var.create_database_credentials_secret
      password_auto_generated  = var.generate_database_password
    }
    access_control = {
      iam_policy_created = true
      role_access_count  = length(var.application_role_arns)
    }
  }
}