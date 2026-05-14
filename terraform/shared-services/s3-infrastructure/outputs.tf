# Outputs for Shared S3 Infrastructure Module

# Logging Bucket
output "logging_bucket_name" {
  description = "Name of the centralized logging bucket"
  value       = aws_s3_bucket.logging.bucket
}

output "logging_bucket_arn" {
  description = "ARN of the centralized logging bucket"
  value       = aws_s3_bucket.logging.arn
}

output "logging_bucket_domain_name" {
  description = "Domain name of the logging bucket"
  value       = aws_s3_bucket.logging.bucket_domain_name
}

# Backup Bucket
output "backups_bucket_name" {
  description = "Name of the backups bucket"
  value       = aws_s3_bucket.backups.bucket
}

output "backups_bucket_arn" {
  description = "ARN of the backups bucket"
  value       = aws_s3_bucket.backups.arn
}

output "backups_bucket_domain_name" {
  description = "Domain name of the backups bucket"
  value       = aws_s3_bucket.backups.bucket_domain_name
}

# Static Assets Bucket
output "static_assets_bucket_name" {
  description = "Name of the static assets bucket (if enabled)"
  value       = var.enable_static_assets_bucket ? aws_s3_bucket.static_assets[0].bucket : null
}

output "static_assets_bucket_arn" {
  description = "ARN of the static assets bucket (if enabled)"
  value       = var.enable_static_assets_bucket ? aws_s3_bucket.static_assets[0].arn : null
}

output "static_assets_bucket_domain_name" {
  description = "Domain name of the static assets bucket (if enabled)"
  value       = var.enable_static_assets_bucket ? aws_s3_bucket.static_assets[0].bucket_domain_name : null
}

output "static_assets_bucket_regional_domain_name" {
  description = "Regional domain name of the static assets bucket (if enabled)"
  value       = var.enable_static_assets_bucket ? aws_s3_bucket.static_assets[0].bucket_regional_domain_name : null
}

# Temporary Uploads Bucket
output "temp_uploads_bucket_name" {
  description = "Name of the temporary uploads bucket (if enabled)"
  value       = var.enable_temp_uploads_bucket ? aws_s3_bucket.temp_uploads[0].bucket : null
}

output "temp_uploads_bucket_arn" {
  description = "ARN of the temporary uploads bucket (if enabled)"
  value       = var.enable_temp_uploads_bucket ? aws_s3_bucket.temp_uploads[0].arn : null
}

# CloudFront OAC
output "cloudfront_oac_id" {
  description = "CloudFront Origin Access Control ID (if enabled)"
  value       = var.enable_static_assets_bucket && var.enable_cloudfront ? aws_cloudfront_origin_access_control.static_assets[0].id : null
}

output "cloudfront_oac_etag" {
  description = "CloudFront Origin Access Control ETag (if enabled)"
  value       = var.enable_static_assets_bucket && var.enable_cloudfront ? aws_cloudfront_origin_access_control.static_assets[0].etag : null
}

# Cross-Region Replication
output "backups_replica_bucket_name" {
  description = "Name of the backup replica bucket (if enabled)"
  value       = var.environment == "prod" && var.enable_cross_region_replication ? aws_s3_bucket.backups_replica[0].bucket : null
}

output "replication_role_arn" {
  description = "ARN of the S3 replication IAM role (if enabled)"
  value       = var.environment == "prod" && var.enable_cross_region_replication ? aws_iam_role.replication[0].arn : null
}

# Bucket Information Summary
output "all_buckets" {
  description = "Summary of all created S3 buckets"
  value = {
    logging = {
      name = aws_s3_bucket.logging.bucket
      arn  = aws_s3_bucket.logging.arn
      purpose = "centralized-logging"
    }
    backups = {
      name = aws_s3_bucket.backups.bucket
      arn  = aws_s3_bucket.backups.arn
      purpose = "backup-storage"
    }
    static_assets = var.enable_static_assets_bucket ? {
      name = aws_s3_bucket.static_assets[0].bucket
      arn  = aws_s3_bucket.static_assets[0].arn
      purpose = "static-assets"
    } : null
    temp_uploads = var.enable_temp_uploads_bucket ? {
      name = aws_s3_bucket.temp_uploads[0].bucket
      arn  = aws_s3_bucket.temp_uploads[0].arn
      purpose = "temporary-uploads"
    } : null
  }
}

# Application Integration Information
output "application_integration" {
  description = "Information applications need for S3 integration"
  value = {
    logging_paths = {
      alb_logs         = "s3://${aws_s3_bucket.logging.bucket}/alb-access-logs/"
      application_logs = "s3://${aws_s3_bucket.logging.bucket}/application-logs/"
      security_logs    = "s3://${aws_s3_bucket.logging.bucket}/security-logs/"
      cloudtrail_logs  = "s3://${aws_s3_bucket.logging.bucket}/cloudtrail/"
    }
    backup_paths = {
      database_backups    = "s3://${aws_s3_bucket.backups.bucket}/database/"
      application_backups = "s3://${aws_s3_bucket.backups.bucket}/applications/"
      configuration_backups = "s3://${aws_s3_bucket.backups.bucket}/configurations/"
    }
    static_assets_url = var.enable_static_assets_bucket ? "s3://${aws_s3_bucket.static_assets[0].bucket}/" : null
    temp_uploads_url  = var.enable_temp_uploads_bucket ? "s3://${aws_s3_bucket.temp_uploads[0].bucket}/" : null
  }
}

# Cost Optimization Information
output "cost_optimization" {
  description = "Information about cost optimization features"
  value = {
    lifecycle_policies_enabled = true
    intelligent_tiering_enabled = var.enable_intelligent_tiering
    cross_region_replication = var.enable_cross_region_replication
    storage_transitions = {
      logs_to_ia      = "${var.logs_ia_transition_days} days"
      logs_to_glacier = "${var.logs_glacier_transition_days} days"
      backups_to_ia   = "${var.backup_ia_transition_days} days"
      backups_to_glacier = "${var.backup_glacier_transition_days} days"
      backups_to_deep_archive = "${var.backup_deep_archive_transition_days} days"
    }
    retention_periods = {
      alb_logs         = "${var.alb_logs_retention_days} days"
      application_logs = "${var.application_logs_retention_days} days"
      cloudtrail_logs  = "${var.cloudtrail_logs_retention_days} days"
      database_backups = "${var.backup_retention_days} days"
      temp_files       = "${var.temp_files_retention_days} days"
    }
  }
}

# Security Features
output "security_features" {
  description = "Information about security features enabled"
  value = {
    encryption_type = var.encryption_type
    versioning_enabled = var.enable_versioning
    mfa_delete_enabled = var.environment == "prod" && var.enable_mfa_delete
    public_access_blocked = true
    object_lock_enabled = var.enable_object_lock
    cross_region_replication = var.enable_cross_region_replication
  }
}
