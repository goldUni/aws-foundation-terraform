# Backend configuration for Terraform state management
# This file defines where Terraform stores its state files

terraform {
  backend "s3" {
    # The actual values will be provided via -backend-config flags during terraform init
    # This allows different environments to use different state files
    # Required backend-config parameters:
    # - bucket: S3 bucket name for storing state
    # - key: Path within the bucket for the state file
    # - region: AWS region where the bucket is located
    # - encrypt: Whether to encrypt the state file (recommended: true)
    #
    # Note: DynamoDB locking is temporarily disabled to avoid lock conflicts
    # - dynamodb_table: DynamoDB table for state locking (disabled for now)
  }
}
