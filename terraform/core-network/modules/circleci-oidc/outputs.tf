# Output the OIDC Provider information
output "oidc_provider_arn" {
  description = "ARN of the CircleCI OIDC provider (existing or newly created)"
  value       = local.oidc_provider_arn
}

output "oidc_provider_url" {
  description = "URL of the CircleCI OIDC provider (existing or newly created)"
  value       = local.oidc_provider_url
}

output "oidc_provider_source" {
  description = "Whether the OIDC provider was existing or newly created"
  value = {
    is_existing     = local.use_existing_provider
    organization_id = local.derived_org_id
    auto_detected   = var.circleci_organization_id == "" && local.use_existing_provider
    provider_arn    = local.existing_provider_arn
  }
}

# Output role ARNs for each environment
output "environment_role_arns" {
  description = "Map of environment names to their corresponding IAM role ARNs"
  value = {
    for env, role in aws_iam_role.circleci_role : env => role.arn
  }
}

output "environment_role_names" {
  description = "Map of environment names to their corresponding IAM role names"
  value = {
    for env, role in aws_iam_role.circleci_role : env => role.name
  }
}

# Output Terraform policy ARN
output "terraform_policy_arn" {
  description = "ARN of the Terraform operations policy"
  value       = aws_iam_policy.terraform_policy.arn
}

# Output CircleCI configuration for easy reference
output "circleci_config" {
  description = "CircleCI OIDC configuration parameters"
  value       = local.circleci_config
  sensitive   = false
}

# Output for CircleCI environment variables
output "circleci_environment_variables" {
  description = "Environment variables to configure in CircleCI"
  value = {
    AWS_REGION    = data.aws_region.current.name
    OIDC_AUDIENCE = local.derived_org_id
    # Role ARNs for each environment
    AWS_ROLE_ARN_DEV     = try(aws_iam_role.circleci_role["dev"].arn, "")
    AWS_ROLE_ARN_STAGING = try(aws_iam_role.circleci_role["staging"].arn, "")
    AWS_ROLE_ARN_PROD    = try(aws_iam_role.circleci_role["prod"].arn, "")
  }
}

# Output role session configurations
output "role_session_configs" {
  description = "Role session configuration for each environment"
  value = {
    for env, config in var.environments : env => {
      role_arn             = aws_iam_role.circleci_role[env].arn
      role_session_name    = "${var.session_name_prefix}-${var.project_name}-${env}"
      max_session_duration = config.max_session_duration
    }
  }
}

# Output CloudWatch log group
output "cloudwatch_log_group" {
  description = "CloudWatch log group for OIDC authentication logs"
  value = {
    name = aws_cloudwatch_log_group.circleci_oidc_logs.name
    arn  = aws_cloudwatch_log_group.circleci_oidc_logs.arn
  }
}

# Output security information
output "security_summary" {
  description = "Security configuration summary"
  value = {
    oidc_provider_arn        = local.oidc_provider_arn
    oidc_provider_url        = local.oidc_provider_url
    is_existing_provider     = local.use_existing_provider
    organization_id          = local.derived_org_id
    project_id               = var.circleci_project_id
    environments_configured  = keys(var.environments)
    mfa_required_for_prod    = var.require_mfa_for_prod
    log_retention_days       = var.log_retention_days
    existing_provider_detected = local.existing_provider_arn != ""
  }
}