# Shared Security Services for Example Infrastructure
# Provides centralized security services including KMS, certificates, and WAF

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
    Component   = "shared-security-services"
    Environment = var.environment
    ManagedBy   = "terraform"
  })
}

# KMS Key for general encryption
resource "aws_kms_key" "general" {
  description             = "General encryption key for ${var.project_name} ${var.environment}"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = var.enable_kms_key_rotation

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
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
        Sid    = "Allow use of the key for encryption services"
        Effect = "Allow"
        Principal = {
          Service = [
            "s3.amazonaws.com",
            "rds.amazonaws.com",
            "secretsmanager.amazonaws.com",
            "ssm.amazonaws.com",
            "logs.amazonaws.com"
          ]
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:GenerateDataKeyWithoutPlaintext",
          "kms:DescribeKey"
        ]
        Resource = "*"
      },
      {
        Sid    = "Allow ECR access"
        Effect = "Allow"
        Principal = {
          Service = "ecr.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-general-key"
    Type = "general-encryption"
  })
}

# KMS alias - disabled as it already exists
# To re-enable, set count = 1
resource "aws_kms_alias" "general" {
  count = 0  # Disabled - alias already exists

  name          = "alias/${var.project_name}/${var.environment}/general"
  target_key_id = aws_kms_key.general.key_id

  lifecycle {
    ignore_changes = [name, target_key_id]
  }
}

# NOTE: Database and application-specific KMS keys are now created
# in individual application modules for better isolation and access control

# ACM Certificate for wildcard domain
resource "aws_acm_certificate" "wildcard" {
  count = var.create_wildcard_certificate && var.domain_name != "" ? 1 : 0

  domain_name               = var.domain_name
  subject_alternative_names = var.certificate_alternative_names
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-wildcard-cert"
  })
}

# Route53 records for certificate validation (if Route53 zone is provided)
resource "aws_route53_record" "cert_validation" {
  for_each = var.create_wildcard_certificate && var.domain_name != "" && var.route53_zone_id != "" ? {
    for dvo in aws_acm_certificate.wildcard[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = var.route53_zone_id
}

# Certificate validation
resource "aws_acm_certificate_validation" "wildcard" {
  count = var.create_wildcard_certificate && var.domain_name != "" && var.route53_zone_id != "" ? 1 : 0

  certificate_arn         = aws_acm_certificate.wildcard[0].arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]

  timeouts {
    create = "5m"
  }
}

# WAF Web ACL for application protection
resource "aws_wafv2_web_acl" "main" {
  count = var.enable_waf ? 1 : 0

  name  = "${var.project_name}-${var.environment}-web-acl"
  scope = "CLOUDFRONT" # Change to REGIONAL for ALB

  default_action {
    allow {}
  }

  # Rate limiting rule
  rule {
    name     = "RateLimitRule"
    priority = 1

    override_action {
      none {}
    }

    statement {
      rate_based_statement {
        limit              = var.waf_rate_limit
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimitRule"
      sampled_requests_enabled   = true
    }

    action {
      block {}
    }
  }

  # AWS Managed Core Rule Set
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "CommonRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  # AWS Managed Known Bad Inputs Rule Set
  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "KnownBadInputsRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  # SQL injection protection
  rule {
    name     = "AWSManagedRulesSQLiRuleSet"
    priority = 4

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesSQLiRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "SQLiRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  # IP reputation list
  dynamic "rule" {
    for_each = var.enable_ip_reputation ? [1] : []
    content {
      name     = "AWSManagedRulesAmazonIpReputationList"
      priority = 5

      override_action {
        none {}
      }

      statement {
        managed_rule_group_statement {
          name        = "AWSManagedRulesAmazonIpReputationList"
          vendor_name = "AWS"
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "IpReputationListMetric"
        sampled_requests_enabled   = true
      }
    }
  }

  # Custom IP whitelist/blacklist
  dynamic "rule" {
    for_each = length(var.blocked_ip_addresses) > 0 ? [1] : []
    content {
      name     = "BlockedIPAddresses"
      priority = 6

      action {
        block {}
      }

      statement {
        ip_set_reference_statement {
          arn = aws_wafv2_ip_set.blocked_ips[0].arn
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "BlockedIPAddressesMetric"
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.project_name}${var.environment}WebACL"
    sampled_requests_enabled   = true
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-waf"
  })
}

# IP Set for blocked addresses
resource "aws_wafv2_ip_set" "blocked_ips" {
  count = var.enable_waf && length(var.blocked_ip_addresses) > 0 ? 1 : 0

  name               = "${var.project_name}-${var.environment}-blocked-ips"
  description        = "Blocked IP addresses"
  scope              = "CLOUDFRONT"
  ip_address_version = "IPV4"
  addresses          = var.blocked_ip_addresses

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-blocked-ips"
  })
}

# WAF Logging Configuration
resource "aws_wafv2_web_acl_logging_configuration" "main" {
  count = var.enable_waf && var.enable_waf_logging ? 1 : 0

  resource_arn            = aws_wafv2_web_acl.main[0].arn
  log_destination_configs = [aws_cloudwatch_log_group.waf[0].arn]

  redacted_fields {
    single_header {
      name = "authorization"
    }
  }

  redacted_fields {
    single_header {
      name = "cookie"
    }
  }
}

resource "aws_cloudwatch_log_group" "waf" {
  count = var.enable_waf && var.enable_waf_logging ? 1 : 0

  name              = "/aws/wafv2/${var.project_name}-${var.environment}"
  retention_in_days = var.waf_log_retention_days

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-waf-logs"
  })
}

# Parameter Store for shared configuration
resource "aws_ssm_parameter" "shared_config" {
  for_each = var.shared_parameters

  name  = "/${var.project_name}/${var.environment}/shared/${each.key}"
  type  = each.value.type
  value = each.value.value
  description = "Shared parameter: ${each.key}"
  overwrite = true  # Allow overwrite if parameter exists

  lifecycle {
    ignore_changes = [name, type, description]
  }

  tags = merge(local.common_tags, {
    Name      = "${var.project_name}-${var.environment}-${each.key}"
    Parameter = each.key
  })
}

# Secrets Manager secrets for shared credentials
resource "aws_secretsmanager_secret" "shared_secrets" {
  for_each = toset(var.shared_secret_names)

  name                    = "${var.project_name}/${var.environment}/shared/${each.key}"
  description             = "Shared secret: ${each.key}"
  kms_key_id             = aws_kms_key.general.arn
  recovery_window_in_days = var.environment == "prod" ? 30 : 0

  lifecycle {
    ignore_changes = [name, description, kms_key_id]
  }

  tags = merge(local.common_tags, {
    Name   = "${var.project_name}-${var.environment}-${each.key}"
    Secret = each.key
    Type   = "shared-secret"
  })
}

# GuardDuty (Security Monitoring)
resource "aws_guardduty_detector" "main" {
  count = var.enable_guardduty ? 1 : 0

  enable                       = true
  finding_publishing_frequency = var.guardduty_finding_frequency

  datasources {
    s3_logs {
      enable = var.enable_guardduty_s3_protection
    }
    kubernetes {
      audit_logs {
        enable = var.enable_guardduty_kubernetes_protection
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          enable = var.enable_guardduty_malware_protection
        }
      }
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-guardduty"
  })
}

# Security Hub
resource "aws_securityhub_account" "main" {
  count = var.enable_security_hub ? 1 : 0

  enable_default_standards = var.enable_security_hub_default_standards
}

# AWS Private CA for Internal Certificates
resource "aws_acmpca_certificate_authority" "internal" {
  count = var.create_internal_certificate && var.use_private_ca ? 1 : 0

  certificate_authority_configuration {
    key_algorithm     = "RSA_2048"
    signing_algorithm = "SHA256WITHRSA"

    subject {
      common_name  = "${var.project_name} Internal CA"
      organization = var.project_name
    }
  }

  type = "ROOT"
  permanent_deletion_time_in_days = 7

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-internal-ca"
  })
}

# Activate the Private CA
resource "aws_acmpca_certificate" "internal_ca" {
  count = var.create_internal_certificate && var.use_private_ca ? 1 : 0

  certificate_authority_arn   = aws_acmpca_certificate_authority.internal[0].arn
  certificate_signing_request = aws_acmpca_certificate_authority.internal[0].certificate_signing_request
  signing_algorithm          = "SHA256WITHRSA"

  template_arn = "arn:aws:acm-pca:::template/RootCACertificate/V1"

  validity {
    type  = "YEARS"
    value = 10
  }
}

# Associate CA certificate
resource "aws_acmpca_certificate_authority_certificate" "internal" {
  count = var.create_internal_certificate && var.use_private_ca ? 1 : 0

  certificate_authority_arn = aws_acmpca_certificate_authority.internal[0].arn
  certificate       = aws_acmpca_certificate.internal_ca[0].certificate
  certificate_chain = aws_acmpca_certificate.internal_ca[0].certificate_chain
}

# Request certificate from Private CA
resource "aws_acm_certificate" "internal_private_ca" {
  count = var.create_internal_certificate && var.use_private_ca ? 1 : 0

  domain_name               = var.internal_domain_name
  subject_alternative_names = ["*.${var.internal_domain_name}"]

  certificate_authority_arn = aws_acmpca_certificate_authority.internal[0].arn

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-internal-cert"
    Type = "internal-private-ca"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Fallback: Internal Self-Signed Certificate for Private Services
resource "tls_private_key" "internal" {
  count = var.create_internal_certificate && !var.use_private_ca ? 1 : 0

  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "internal" {
  count = var.create_internal_certificate && !var.use_private_ca ? 1 : 0

  private_key_pem = tls_private_key.internal[0].private_key_pem

  subject {
    common_name  = var.internal_domain_name
    organization = var.project_name
  }

  dns_names = [
    var.internal_domain_name,
    "*.${var.internal_domain_name}"
  ]

  validity_period_hours = var.internal_certificate_validity_hours

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}

# Import internal self-signed certificate to ACM
resource "aws_acm_certificate" "internal_self_signed" {
  count = var.create_internal_certificate && !var.use_private_ca ? 1 : 0

  certificate_body = tls_self_signed_cert.internal[0].cert_pem
  private_key      = tls_private_key.internal[0].private_key_pem

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-internal-cert"
    Type = "internal-self-signed"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Public ACM Certificate for internal subdomains
resource "aws_acm_certificate" "internal_public" {
  count = var.create_internal_public_certificate ? 1 : 0

  domain_name               = var.internal_public_domain_name
  subject_alternative_names = ["*.${var.internal_public_domain_name}"]

  validation_method = "DNS"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-internal-public-cert"
    Type = "internal-public-acm"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# DNS validation records (to be created in the public zone)
resource "aws_route53_record" "internal_public_validation" {
  for_each = var.create_internal_public_certificate ? {
    for dvo in aws_acm_certificate.internal_public[0].domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = var.public_domain_zone_id
}

# Certificate validation
resource "aws_acm_certificate_validation" "internal_public" {
  count = var.create_internal_public_certificate ? 1 : 0

  certificate_arn         = aws_acm_certificate.internal_public[0].arn
  validation_record_fqdns = [for record in aws_route53_record.internal_public_validation : record.fqdn]
}

# Data sources for domain hosted zones
data "aws_route53_zone" "domain_zones" {
  for_each = var.domain_certificates

  name         = "${each.value.domain_name}."
  private_zone = false
}

# Multiple Domain Certificates
resource "aws_acm_certificate" "domain_certs" {
  for_each = var.domain_certificates

  domain_name = each.value.domain_name
  subject_alternative_names = each.value.create_wildcard ? concat(["*.${each.value.domain_name}"], each.value.subject_alternative_names) : each.value.subject_alternative_names

  validation_method = "DNS"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-${each.key}-cert"
    Type = "public-domain-acm"
    Domain = each.value.domain_name
  })

  lifecycle {
    create_before_destroy = true
  }
}

# DNS validation records for domain certificates
resource "aws_route53_record" "domain_cert_validation" {
  for_each = merge([
    for cert_key, cert_config in var.domain_certificates : {
      for dvo in aws_acm_certificate.domain_certs[cert_key].domain_validation_options :
      "${cert_key}-${dvo.domain_name}" => {
        cert_key    = cert_key
        zone_id     = data.aws_route53_zone.domain_zones[cert_key].zone_id
        name        = dvo.resource_record_name
        record      = dvo.resource_record_value
        type        = dvo.resource_record_type
      }
    }
  ]...)

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = each.value.zone_id
}

# Certificate validation for domain certificates
resource "aws_acm_certificate_validation" "domain_certs" {
  for_each = var.domain_certificates

  certificate_arn = aws_acm_certificate.domain_certs[each.key].arn
  validation_record_fqdns = [
    for record_key, record in aws_route53_record.domain_cert_validation :
    record.fqdn
    if startswith(record_key, "${each.key}-")
  ]

  timeouts {
    create = "5m"
  }
}

# Enable AWS Config (if not already enabled by monitoring stack)
resource "aws_securityhub_standards_subscription" "cis" {
  count = var.enable_security_hub && var.enable_cis_standard ? 1 : 0

  standards_arn = "arn:aws:securityhub:${local.region}::standard/cis-aws-foundations-benchmark/v/1.2.0"
  depends_on    = [aws_securityhub_account.main]
}

resource "aws_securityhub_standards_subscription" "aws_foundational" {
  count = var.enable_security_hub && var.enable_foundational_standard ? 1 : 0

  standards_arn = "arn:aws:securityhub:${local.region}::standard/aws-foundational-security/v/1.0.0"
  depends_on    = [aws_securityhub_account.main]
}
