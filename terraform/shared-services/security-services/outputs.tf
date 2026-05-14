# Outputs for Shared Security Services Module

# KMS Keys
output "general_kms_key_id" {
  description = "ID of the general encryption KMS key"
  value       = aws_kms_key.general.key_id
}

output "general_kms_key_arn" {
  description = "ARN of the general encryption KMS key"
  value       = aws_kms_key.general.arn
}

output "general_kms_alias_name" {
  description = "Name of the general KMS key alias"
  value       = length(aws_kms_alias.general) > 0 ? aws_kms_alias.general[0].name : "alias/${var.project_name}/${var.environment}/general"
}

# Database and secrets KMS keys are now created per-application

# ACM Certificate
output "wildcard_certificate_arn" {
  description = "ARN of the wildcard certificate (if enabled)"
  value       = var.create_wildcard_certificate && var.domain_name != "" ? aws_acm_certificate.wildcard[0].arn : null
}

output "domain_certificate_arns" {
  description = "Map of domain certificate ARNs"
  value       = { for k, v in aws_acm_certificate.domain_certs : k => v.arn }
}

output "available_certificates" {
  description = "All available certificate ARNs"
  value = merge(
    var.create_wildcard_certificate && var.domain_name != "" ? {
      wildcard = aws_acm_certificate.wildcard[0].arn
    } : {},
    var.create_internal_certificate ? {
      internal = aws_acm_certificate.internal_self_signed[0].arn
    } : {},
    { for k, v in aws_acm_certificate.domain_certs : k => v.arn }
  )
}

output "wildcard_certificate_domain_name" {
  description = "Domain name of the wildcard certificate (if enabled)"
  value       = var.create_wildcard_certificate && var.domain_name != "" ? aws_acm_certificate.wildcard[0].domain_name : null
}

# Internal Self-Signed Certificate
output "internal_certificate_arn" {
  description = "ARN of the internal self-signed certificate (if enabled)"
  value       = var.create_internal_certificate ? aws_acm_certificate.internal_self_signed[0].arn : null
}

output "internal_certificate_domain_name" {
  description = "Domain name of the internal certificate (if enabled)"
  value       = var.create_internal_certificate ? var.internal_domain_name : null
}

output "certificate_validation_records" {
  description = "Certificate validation DNS records (if Route53 validation is used)"
  value = var.create_wildcard_certificate && var.domain_name != "" && var.route53_zone_id != "" ? {
    for record in aws_route53_record.cert_validation : record.name => {
      name  = record.name
      type  = record.type
      value = record.records[0]
    }
  } : {}
}

# WAF
output "waf_web_acl_id" {
  description = "ID of the WAF Web ACL (if enabled)"
  value       = var.enable_waf ? aws_wafv2_web_acl.main[0].id : null
}

output "waf_web_acl_arn" {
  description = "ARN of the WAF Web ACL (if enabled)"
  value       = var.enable_waf ? aws_wafv2_web_acl.main[0].arn : null
}

output "waf_web_acl_name" {
  description = "Name of the WAF Web ACL (if enabled)"
  value       = var.enable_waf ? aws_wafv2_web_acl.main[0].name : null
}

output "waf_ip_set_arn" {
  description = "ARN of the WAF IP set for blocked addresses (if enabled)"
  value       = var.enable_waf && length(var.blocked_ip_addresses) > 0 ? aws_wafv2_ip_set.blocked_ips[0].arn : null
}

output "waf_log_group_name" {
  description = "Name of the WAF CloudWatch log group (if logging is enabled)"
  value       = var.enable_waf && var.enable_waf_logging ? aws_cloudwatch_log_group.waf[0].name : null
}

# Parameter Store
output "parameter_store_parameters" {
  description = "Map of created Parameter Store parameters"
  value = {
    for key, param in aws_ssm_parameter.shared_config : key => {
      name = param.name
      type = param.type
      arn  = param.arn
    }
  }
}

# Secrets Manager
output "secrets_manager_secrets" {
  description = "Map of created Secrets Manager secrets"
  value = {
    for key, secret in aws_secretsmanager_secret.shared_secrets : key => {
      name = secret.name
      arn  = secret.arn
    }
  }
}

# GuardDuty
output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector (if enabled)"
  value       = var.enable_guardduty ? aws_guardduty_detector.main[0].id : null
}

output "guardduty_detector_arn" {
  description = "ARN of the GuardDuty detector (if enabled)"
  value       = var.enable_guardduty ? aws_guardduty_detector.main[0].arn : null
}

# Security Hub
output "security_hub_account_id" {
  description = "AWS account ID where Security Hub is enabled (if enabled)"
  value       = var.enable_security_hub ? aws_securityhub_account.main[0].id : null
}

output "security_hub_standards" {
  description = "List of enabled Security Hub standards"
  value = {
    cis_enabled           = var.enable_security_hub && var.enable_cis_standard
    foundational_enabled  = var.enable_security_hub && var.enable_foundational_standard
  }
}

# Security Services Summary
output "security_services_summary" {
  description = "Summary of all security services deployed"
  value = {
    kms = {
      shared_general_key_available = true
      key_rotation_enabled         = var.enable_kms_key_rotation
      note                        = "Application-specific KMS keys created per application"
    }
    certificates = {
      wildcard_cert_available = var.create_wildcard_certificate && var.domain_name != ""
      internal_cert_available = var.create_internal_certificate
      domain_name            = var.domain_name
      internal_domain_name   = var.internal_domain_name
    }
    waf = {
      enabled           = var.enable_waf
      rate_limit        = var.waf_rate_limit
      ip_reputation     = var.enable_ip_reputation
      logging_enabled   = var.enable_waf_logging
    }
    secrets_management = {
      parameter_store_count = length(var.shared_parameters)
      secrets_manager_count = length(var.shared_secret_names)
    }
    monitoring = {
      guardduty_enabled    = var.enable_guardduty
      security_hub_enabled = var.enable_security_hub
    }
  }
}

# Application Integration Information
output "application_integration" {
  description = "Information applications need for security service integration"
  value = {
    encryption = {
      shared_kms_key_id     = aws_kms_key.general.key_id
      shared_kms_key_arn    = aws_kms_key.general.arn
      shared_kms_alias_name = length(aws_kms_alias.general) > 0 ? aws_kms_alias.general[0].name : "alias/${var.project_name}/${var.environment}/general"
    }
    waf = {
      web_acl_arn = var.enable_waf ? aws_wafv2_web_acl.main[0].arn : null
    }
    certificates = {
      wildcard_cert_arn = var.create_wildcard_certificate && var.domain_name != "" ? aws_acm_certificate.wildcard[0].arn : null
      internal_cert_arn = var.create_internal_certificate ? aws_acm_certificate.internal_self_signed[0].arn : null
    }
    parameter_paths = {
      shared_config_prefix = "/${var.project_name}/${var.environment}/shared/"
    }
    secrets_paths = {
      shared_secrets_prefix = "${var.project_name}/${var.environment}/shared/"
    }
  }
}
