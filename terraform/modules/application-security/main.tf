# Application-Specific Security Services
# Provides dedicated encryption keys, secrets, and parameters for individual applications

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
  
  common_tags = merge(var.tags, {
    Component   = "application-security"
    Application = var.application_name
    Environment = var.environment
    ManagedBy   = "terraform"
  })
}

# Application-specific KMS Key for database encryption
resource "aws_kms_key" "database" {
  count = var.create_database_kms_key ? 1 : 0
  
  description             = "Database encryption key for ${var.application_name} ${var.environment}"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = var.enable_kms_key_rotation
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow database services for this application"
        Effect = "Allow"
        Principal = {
          Service = [
            "rds.amazonaws.com",
            "elasticache.amazonaws.com",
            "opensearch.amazonaws.com"
          ]
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:GenerateDataKeyWithoutPlaintext",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = [
              "rds.${local.region}.amazonaws.com",
              "elasticache.${local.region}.amazonaws.com",
              "es.${local.region}.amazonaws.com"
            ]
          }
        }
      }],
      length(var.application_role_arns) > 0 ? [{
        Sid    = "Allow application ECS tasks"
        Effect = "Allow"
        Principal = {
          AWS = var.application_role_arns
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = [
              "rds.${local.region}.amazonaws.com",
              "elasticache.${local.region}.amazonaws.com"
            ]
          }
        }
      }] : []
    )
  })
  
  tags = merge(local.common_tags, {
    Name = "${var.application_name}-${var.environment}-database-key"
    Type = "database-encryption"
  })
}

resource "aws_kms_alias" "database" {
  count = var.create_database_kms_key ? 1 : 0
  
  name          = "alias/${var.project_name}/${var.environment}/${var.application_name}/database"
  target_key_id = aws_kms_key.database[0].key_id
}

# Application-specific KMS Key for secrets encryption
resource "aws_kms_key" "secrets" {
  count = var.create_secrets_kms_key ? 1 : 0
  
  description             = "Secrets encryption key for ${var.application_name} ${var.environment}"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = var.enable_kms_key_rotation
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow Secrets Manager and Parameter Store"
        Effect = "Allow"
        Principal = {
          Service = [
            "secretsmanager.amazonaws.com",
            "ssm.amazonaws.com"
          ]
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:GenerateDataKeyWithoutPlaintext",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }],
      length(var.application_role_arns) > 0 ? [{
        Sid    = "Allow application ECS tasks"
        Effect = "Allow"
        Principal = {
          AWS = var.application_role_arns
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }] : []
    )
  })
  
  tags = merge(local.common_tags, {
    Name = "${var.application_name}-${var.environment}-secrets-key"
    Type = "secrets-encryption"
  })
}

resource "aws_kms_alias" "secrets" {
  count = var.create_secrets_kms_key ? 1 : 0
  
  name          = "alias/${var.project_name}/${var.environment}/${var.application_name}/secrets"
  target_key_id = aws_kms_key.secrets[0].key_id
}

# Application-specific Parameter Store parameters
resource "aws_ssm_parameter" "app_config" {
  for_each = var.application_parameters
  
  name        = "/${var.project_name}/${var.environment}/${var.application_name}/${each.key}"
  type        = each.value.type
  value       = each.value.value
  description = "Application parameter: ${each.key}"
  
  # Use application secrets KMS key if available, otherwise shared KMS key
  key_id = each.value.type == "SecureString" ? (
    var.create_secrets_kms_key ? aws_kms_key.secrets[0].arn : var.shared_kms_key_arn
  ) : null
  
  tags = merge(local.common_tags, {
    Name      = "${var.application_name}-${var.environment}-${each.key}"
    Parameter = each.key
    Type      = "application-parameter"
  })
}

# Application-specific Secrets Manager secrets
resource "aws_secretsmanager_secret" "app_secrets" {
  for_each = toset(var.application_secret_names)
  
  name                    = "${var.project_name}/${var.environment}/${var.application_name}/${each.key}"
  description             = "Application secret: ${each.key}"
  kms_key_id             = var.create_secrets_kms_key ? aws_kms_key.secrets[0].arn : var.shared_kms_key_arn
  recovery_window_in_days = var.environment == "prod" ? 30 : 0
  
  tags = merge(local.common_tags, {
    Name   = "${var.application_name}-${var.environment}-${each.key}"
    Secret = each.key
    Type   = "application-secret"
  })
}

# Database credentials secret (common pattern)
resource "aws_secretsmanager_secret" "database_credentials" {
  count = var.create_database_credentials_secret ? 1 : 0
  
  name                    = "${var.project_name}/${var.environment}/${var.application_name}/database-credentials"
  description             = "Database credentials for ${var.application_name}"
  kms_key_id             = var.create_secrets_kms_key ? aws_kms_key.secrets[0].arn : var.shared_kms_key_arn
  recovery_window_in_days = var.environment == "prod" ? 30 : 0
  
  tags = merge(local.common_tags, {
    Name   = "${var.application_name}-${var.environment}-database-credentials"
    Secret = "database-credentials"
    Type   = "application-database-secret"
  })
}

# Generate random password for database (if requested)
resource "random_password" "database_password" {
  count = var.create_database_credentials_secret && var.generate_database_password ? 1 : 0
  
  length  = 32
  special = true
}

# Store the generated database credentials
resource "aws_secretsmanager_secret_version" "database_credentials" {
  count = var.create_database_credentials_secret && var.generate_database_password ? 1 : 0
  
  secret_id = aws_secretsmanager_secret.database_credentials[0].id
  secret_string = jsonencode({
    username = var.database_username
    password = random_password.database_password[0].result
    engine   = var.database_engine
    host     = var.database_host
    port     = var.database_port
    dbname   = var.database_name
  })
}

# IAM policy for application to access its own secrets and parameters
data "aws_iam_policy_document" "app_secrets_access" {
  statement {
    sid    = "AllowParameterStoreAccess"
    effect = "Allow"
    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:GetParametersByPath"
    ]
    resources = [
      "arn:aws:ssm:${local.region}:${local.account_id}:parameter/${var.project_name}/${var.environment}/${var.application_name}/*",
      "arn:aws:ssm:${local.region}:${local.account_id}:parameter/${var.project_name}/${var.environment}/shared/*"
    ]
  }
  
  statement {
    sid    = "AllowSecretsManagerAccess"
    effect = "Allow"
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret"
    ]
    resources = [
      "arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:${var.project_name}/${var.environment}/${var.application_name}/*",
      "arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:${var.project_name}/${var.environment}/shared/*"
    ]
  }
  
  statement {
    sid    = "AllowKMSDecrypt"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:DescribeKey"
    ]
    resources = compact(concat(
      var.create_secrets_kms_key ? [aws_kms_key.secrets[0].arn] : [],
      var.create_database_kms_key ? [aws_kms_key.database[0].arn] : [],
      [var.shared_kms_key_arn]
    ))
  }
}

resource "aws_iam_policy" "app_secrets_access" {
  name_prefix = "${var.application_name}-${var.environment}-secrets-"
  description = "Allow ${var.application_name} access to its secrets and parameters"
  policy      = data.aws_iam_policy_document.app_secrets_access.json
  
  tags = local.common_tags
}