# Shared S3 Infrastructure for Example
# Provides centralized storage services for logging, backups, and static assets

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
      configuration_aliases = [aws.replica]
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

# Random suffix for globally unique bucket names
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

locals {
  bucket_suffix = random_id.bucket_suffix.hex

  common_tags = merge(var.tags, {
    Component   = "shared-s3-infrastructure"
    Environment = var.environment
    ManagedBy   = "terraform"
  })
}

# Centralized Logging Bucket
resource "aws_s3_bucket" "logging" {
  bucket        = "${var.project_name}-${var.environment}-logging-${local.bucket_suffix}"
  force_destroy = var.environment != "prod" # Allow destruction in non-prod

  tags = merge(local.common_tags, {
    Name    = "${var.project_name}-${var.environment}-logging"
    Purpose = "centralized-logging"
  })
}

resource "aws_s3_bucket_versioning" "logging" {
  bucket = aws_s3_bucket.logging.id
  versioning_configuration {
    status = var.enable_versioning ? "Enabled" : "Suspended"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "logging" {
  bucket = aws_s3_bucket.logging.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.encryption_type == "KMS" ? "aws:kms" : "AES256"
      kms_master_key_id = var.encryption_type == "KMS" ? var.kms_key_id : null
    }
    bucket_key_enabled = var.encryption_type == "KMS"
  }
}

resource "aws_s3_bucket_public_access_block" "logging" {
  bucket = aws_s3_bucket.logging.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Lifecycle policy for logging bucket
resource "aws_s3_bucket_lifecycle_configuration" "logging" {
  bucket = aws_s3_bucket.logging.id

  rule {
    id     = "logging-lifecycle"
    status = "Enabled"

    # ALB access logs
    filter {
      prefix = "alb-access-logs/"
    }

    expiration {
      days = var.alb_logs_retention_days
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }

  rule {
    id     = "cloudtrail-logs"
    status = "Enabled"

    filter {
      prefix = "cloudtrail/"
    }

    expiration {
      days = var.cloudtrail_logs_retention_days
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }

  rule {
    id     = "application-logs"
    status = "Enabled"

    filter {
      prefix = "application-logs/"
    }

    transition {
      days          = var.logs_ia_transition_days
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = var.logs_glacier_transition_days
      storage_class = "GLACIER"
    }

    expiration {
      days = var.application_logs_retention_days
    }
  }
}

# Shared Backup Storage Bucket
resource "aws_s3_bucket" "backups" {
  bucket        = "${var.project_name}-${var.environment}-backups-${local.bucket_suffix}"
  force_destroy = var.environment != "prod"

  tags = merge(local.common_tags, {
    Name    = "${var.project_name}-${var.environment}-backups"
    Purpose = "backup-storage"
  })
}

resource "aws_s3_bucket_versioning" "backups" {
  bucket = aws_s3_bucket.backups.id
  versioning_configuration {
    status = "Enabled" # Always enable versioning for backups
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.encryption_type == "KMS" ? "aws:kms" : "AES256"
      kms_master_key_id = var.encryption_type == "KMS" ? var.kms_key_id : null
    }
    bucket_key_enabled = var.encryption_type == "KMS"
  }
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket = aws_s3_bucket.backups.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Note: MFA Delete must be enabled via AWS CLI after bucket creation
# aws s3api put-bucket-versioning --bucket BUCKET --versioning-configuration Status=Enabled,MFADelete=Enabled --mfa "SERIAL TOKEN"

# Lifecycle policy for backups
resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    id     = "database-backups"
    status = "Enabled"

    filter {
      prefix = "database/"
    }

    transition {
      days          = var.backup_ia_transition_days
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = var.backup_glacier_transition_days
      storage_class = "GLACIER"
    }

    transition {
      days          = var.backup_deep_archive_transition_days
      storage_class = "DEEP_ARCHIVE"
    }

    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "STANDARD_IA"
    }

    noncurrent_version_transition {
      noncurrent_days = 60
      storage_class   = "GLACIER"
    }

    # Keep backups for specified retention period
    expiration {
      days = var.backup_retention_days
    }

    noncurrent_version_expiration {
      noncurrent_days = var.backup_retention_days
    }
  }

  rule {
    id     = "application-backups"
    status = "Enabled"

    filter {
      prefix = "applications/"
    }

    transition {
      days          = 30  # AWS minimum for STANDARD_IA
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 60  # Must be > IA transition
      storage_class = "GLACIER"
    }

    expiration {
      days = var.application_backup_retention_days
    }
  }
}

# Static Assets Bucket (with CloudFront support)
resource "aws_s3_bucket" "static_assets" {
  count = var.enable_static_assets_bucket ? 1 : 0

  bucket        = "${var.project_name}-${var.environment}-static-assets-${local.bucket_suffix}"
  force_destroy = var.environment != "prod"

  tags = merge(local.common_tags, {
    Name    = "${var.project_name}-${var.environment}-static-assets"
    Purpose = "static-assets"
  })
}

resource "aws_s3_bucket_versioning" "static_assets" {
  count = var.enable_static_assets_bucket ? 1 : 0

  bucket = aws_s3_bucket.static_assets[0].id
  versioning_configuration {
    status = var.enable_versioning ? "Enabled" : "Suspended"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "static_assets" {
  count = var.enable_static_assets_bucket ? 1 : 0

  bucket = aws_s3_bucket.static_assets[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Public read access for static assets (if enabled)
resource "aws_s3_bucket_public_access_block" "static_assets" {
  count = var.enable_static_assets_bucket ? 1 : 0

  bucket = aws_s3_bucket.static_assets[0].id

  block_public_acls       = !var.allow_public_static_assets
  block_public_policy     = !var.allow_public_static_assets
  ignore_public_acls      = !var.allow_public_static_assets
  restrict_public_buckets = !var.allow_public_static_assets
}

resource "aws_s3_bucket_policy" "static_assets_public_read" {
  count = var.enable_static_assets_bucket && var.allow_public_static_assets ? 1 : 0

  bucket = aws_s3_bucket.static_assets[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.static_assets[0].arn}/*"
      }
    ]
  })
}

# CloudFront Origin Access Control for static assets
resource "aws_cloudfront_origin_access_control" "static_assets" {
  count = var.enable_static_assets_bucket && var.enable_cloudfront ? 1 : 0

  name                              = "${var.project_name}-${var.environment}-static-assets-oac"
  description                       = "OAC for static assets bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Temporary/Upload Bucket for file processing
resource "aws_s3_bucket" "temp_uploads" {
  count = var.enable_temp_uploads_bucket ? 1 : 0

  bucket        = "${var.project_name}-${var.environment}-temp-uploads-${local.bucket_suffix}"
  force_destroy = true # Always allow destruction of temp bucket

  tags = merge(local.common_tags, {
    Name    = "${var.project_name}-${var.environment}-temp-uploads"
    Purpose = "temporary-uploads"
  })
}

resource "aws_s3_bucket_server_side_encryption_configuration" "temp_uploads" {
  count = var.enable_temp_uploads_bucket ? 1 : 0

  bucket = aws_s3_bucket.temp_uploads[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "temp_uploads" {
  count = var.enable_temp_uploads_bucket ? 1 : 0

  bucket = aws_s3_bucket.temp_uploads[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Auto-cleanup policy for temp uploads
resource "aws_s3_bucket_lifecycle_configuration" "temp_uploads" {
  count = var.enable_temp_uploads_bucket ? 1 : 0

  bucket = aws_s3_bucket.temp_uploads[0].id

  rule {
    id     = "auto-cleanup"
    status = "Enabled"

    filter {}

    expiration {
      days = var.temp_files_retention_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }

    noncurrent_version_expiration {
      noncurrent_days = var.temp_files_retention_days
    }
  }
}

# Cross-region replication for critical buckets (production only)
resource "aws_s3_bucket" "backups_replica" {
  count = var.environment == "prod" && var.enable_cross_region_replication ? 1 : 0

  provider = aws.replica
  bucket   = "${var.project_name}-${var.environment}-backups-replica-${local.bucket_suffix}"

  tags = merge(local.common_tags, {
    Name    = "${var.project_name}-${var.environment}-backups-replica"
    Purpose = "backup-replica"
  })
}

# IAM role for S3 replication
resource "aws_iam_role" "replication" {
  count = var.environment == "prod" && var.enable_cross_region_replication ? 1 : 0

  name_prefix = "${var.project_name}-s3-replication-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "replication" {
  count = var.environment == "prod" && var.enable_cross_region_replication ? 1 : 0

  name_prefix = "s3-replication-policy-"
  role        = aws_iam_role.replication[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:GetReplicationConfiguration",
          "s3:ListBucket"
        ]
        Effect = "Allow"
        Resource = [
          aws_s3_bucket.backups.arn
        ]
      },
      {
        Action = [
          "s3:GetObjectVersionForReplication",
          "s3:GetObjectVersionAcl"
        ]
        Effect = "Allow"
        Resource = [
          "${aws_s3_bucket.backups.arn}/*"
        ]
      },
      {
        Action = [
          "s3:ReplicateObject",
          "s3:ReplicateDelete"
        ]
        Effect = "Allow"
        Resource = [
          "${aws_s3_bucket.backups_replica[0].arn}/*"
        ]
      }
    ]
  })
}

# S3 bucket notification for processing workflows
resource "aws_s3_bucket_notification" "temp_uploads" {
  count = var.enable_temp_uploads_bucket && var.enable_s3_notifications ? 1 : 0

  bucket = aws_s3_bucket.temp_uploads[0].id

  # Example: Trigger Lambda on file upload
  dynamic "lambda_function" {
    for_each = var.lambda_processors
    content {
      lambda_function_arn = lambda_function.value.arn
      events             = ["s3:ObjectCreated:*"]
      filter_prefix      = lambda_function.value.prefix
      filter_suffix      = lambda_function.value.suffix
    }
  }

  # Example: Send to SQS for batch processing
  dynamic "queue" {
    for_each = var.sqs_processors
    content {
      queue_arn = queue.value.arn
      events    = ["s3:ObjectCreated:*"]
    }
  }
}
