# Outputs for Shared ECR Registry Module

# Application Repository Outputs
output "application_repository_urls" {
  description = "Map of application repository URLs"
  value = {
    for name, repo in aws_ecr_repository.applications : name => repo.repository_url
  }
}

output "application_repository_arns" {
  description = "Map of application repository ARNs"
  value = {
    for name, repo in aws_ecr_repository.applications : name => repo.arn
  }
}

output "application_repository_names" {
  description = "Map of application repository names"
  value = {
    for name, repo in aws_ecr_repository.applications : name => repo.name
  }
}

# Base Image Repository Outputs
output "base_image_repository_urls" {
  description = "Map of base image repository URLs"
  value = {
    for name, repo in aws_ecr_repository.base_images : name => repo.repository_url
  }
}

output "base_image_repository_arns" {
  description = "Map of base image repository ARNs"
  value = {
    for name, repo in aws_ecr_repository.base_images : name => repo.arn
  }
}

output "base_image_repository_names" {
  description = "Map of base image repository names"
  value = {
    for name, repo in aws_ecr_repository.base_images : name => repo.name
  }
}

# All Repository Information (combined)
output "all_repositories" {
  description = "Complete information about all repositories"
  value = {
    applications = {
      for name, repo in aws_ecr_repository.applications : name => {
        name = repo.name
        url  = repo.repository_url
        arn  = repo.arn
      }
    }
    base_images = {
      for name, repo in aws_ecr_repository.base_images : name => {
        name = repo.name
        url  = repo.repository_url
        arn  = repo.arn
      }
    }
  }
}

# IAM Role Outputs
output "ecr_operations_role_arn" {
  description = "ARN of the ECR operations role (if created)"
  value       = var.create_ecr_operations_role ? aws_iam_role.ecr_operations[0].arn : null
}

output "ecr_operations_role_name" {
  description = "Name of the ECR operations role (if created)"
  value       = var.create_ecr_operations_role ? aws_iam_role.ecr_operations[0].name : null
}

# Registry Information
output "registry_id" {
  description = "AWS account ID (registry ID)"
  value       = aws_ecr_repository.applications[keys(aws_ecr_repository.applications)[0]].registry_id
}

# Quick Reference for CI/CD
output "docker_login_command" {
  description = "AWS CLI command to login to ECR"
  value       = "aws ecr get-login-password --region ${data.aws_region.current.name} | docker login --username AWS --password-stdin ${data.aws_caller_identity.current.account_id}.dkr.ecr.${data.aws_region.current.name}.amazonaws.com"
}

# Data sources for outputs
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}
