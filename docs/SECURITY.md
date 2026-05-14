# Security Best Practices

This document outlines security best practices for deploying and operating infrastructure with Terraform AWS Foundation.

## Table of Contents

- [Security Principles](#security-principles)
- [Pre-Deployment Security](#pre-deployment-security)
- [Network Security](#network-security)
- [IAM and Access Control](#iam-and-access-control)
- [Data Protection](#data-protection)
- [Monitoring and Compliance](#monitoring-and-compliance)
- [Incident Response](#incident-response)
- [Security Checklist](#security-checklist)

---

## Security Principles

### Defense in Depth

Security is implemented at multiple layers:

1. **Network Layer** - VPC, subnets, NACLs, security groups
2. **Identity Layer** - IAM roles, policies, MFA
3. **Application Layer** - Input validation, authentication, authorization
4. **Data Layer** - Encryption at rest and in transit
5. **Monitoring Layer** - CloudWatch, CloudTrail, GuardDuty

### Least Privilege

- Grant minimum permissions necessary
- Use specific resource ARNs in policies
- Implement time-limited access where possible
- Regular access reviews

### Zero Trust

- Never trust, always verify
- Authenticate and authorize every request
- Minimize blast radius of security breaches
- Assume breach mentality

---

## Pre-Deployment Security

### 1. Secure Your Development Environment

```bash
# Use AWS profiles (never hardcode credentials)
aws configure --profile production

# Enable MFA for AWS CLI
aws sts get-session-token --serial-number arn:aws:iam::ACCOUNT:mfa/USER --token-code 123456

# Use environment variables for temporary credentials
export AWS_PROFILE=production
export AWS_REGION=us-east-1
```

### 2. Protect Terraform State

The state file contains sensitive data and must be protected:

```hcl
terraform {
  backend "s3" {
    bucket         = "secure-terraform-state"
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true              # Encrypt state file
    dynamodb_table = "terraform-locks" # Prevent concurrent modifications
    kms_key_id     = "arn:aws:kms:..." # Use customer-managed key
  }
}
```

**State File Protection Checklist**:
- Enable S3 bucket encryption
- Enable S3 versioning (recover from mistakes)
- Block public access to S3 bucket
- Use IAM policies to restrict access
- Enable S3 access logging
- Use DynamoDB for state locking
- Regular state file backups

### 3. Never Commit Secrets

```bash
# Use .gitignore
*.tfvars          # Variable files may contain secrets
*.pem             # SSH keys
*.key             # Private keys
.env              # Environment files
*credentials*     # Any credentials files
```

**Instead, use**:
- AWS Secrets Manager
- AWS Systems Manager Parameter Store
- Environment variables
- CI/CD secret storage

### 4. Code Scanning

Use security scanning tools:

```bash
# tfsec - Terraform security scanner
brew install tfsec
tfsec .

# Checkov - Policy-as-code scanner
pip install checkov
checkov -d .

# Terrascan - Detect compliance violations
brew install terrascan
terrascan scan
```

---

## Network Security

### 1. VPC Configuration

**Isolate Resources**:
```hcl
# Use private subnets for applications and databases
resource "aws_subnet" "app" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-1a"

  # NEVER enable auto-assign public IP for private subnets
  map_public_ip_on_launch = false
}
```

**Enable VPC Flow Logs**:
```hcl
resource "aws_flow_log" "main" {
  vpc_id          = aws_vpc.main.id
  traffic_type    = "ALL"  # Log all traffic
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn

  tags = {
    Name = "vpc-flow-logs"
  }
}
```

### 2. Security Groups

**Principle of Least Privilege**:

```hcl
# BAD: Too permissive
resource "aws_security_group" "bad" {
  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Open to the world!
  }
}

# GOOD: Specific rules
resource "aws_security_group" "good" {
  # Allow HTTPS from ALB only
  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]  # Specific source
  }

  # Allow database access from app tier only
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }
}
```

**Security Group Best Practices**:
- Use security group IDs (not CIDR blocks) for internal traffic
- Document each rule with a description
- Regular audit of rules
- Remove unused security groups
- Use separate security groups per tier

### 3. Network ACLs

Add an additional layer of defense:

```hcl
resource "aws_network_acl" "app" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = aws_subnet.app[*].id

  # Allow inbound from ALB subnets
  ingress {
    rule_no    = 100
    protocol   = "tcp"
    from_port  = 3000
    to_port    = 3000
    cidr_block = "10.0.0.0/22"  # Public subnet CIDR
    action     = "allow"
  }

  # Deny all other inbound
  ingress {
    rule_no    = 999
    protocol   = "-1"
    from_port  = 0
    to_port    = 0
    cidr_block = "0.0.0.0/0"
    action     = "deny"
  }
}
```

### 4. WAF Protection

Protect ALB with AWS WAF:

```hcl
resource "aws_wafv2_web_acl" "main" {
  name  = "app-waf"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  # AWS Managed Rules
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 1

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
      metric_name                = "CommonRuleSet"
      sampled_requests_enabled   = true
    }
  }

  # Rate limiting
  rule {
    name     = "RateLimitRule"
    priority = 2

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = 2000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimit"
      sampled_requests_enabled   = true
    }
  }
}
```

---

## IAM and Access Control

### 1. IAM Roles (Not Users)

**For Applications**:
```hcl
# ECS Task Role - Application permissions
resource "aws_iam_role" "ecs_task" {
  name = "app-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
    }]
  })
}

# Attach specific policies (not AdministratorAccess!)
resource "aws_iam_role_policy" "s3_access" {
  name = "s3-access"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:PutObject"
      ]
      Resource = "arn:aws:s3:::my-app-bucket/*"  # Specific bucket
    }]
  })
}
```

### 2. Use Conditions in Policies

```hcl
resource "aws_iam_role_policy" "restricted" {
  name = "restricted-access"
  role = aws_iam_role.app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "s3:*"
      Resource = "arn:aws:s3:::my-bucket/*"

      Condition = {
        # Require encryption
        StringEquals = {
          "s3:x-amz-server-side-encryption" = "AES256"
        }

        # Restrict to VPC
        StringEquals = {
          "aws:SourceVpc" = aws_vpc.main.id
        }

        # Require MFA for delete
        BoolIfExists = {
          "aws:MultiFactorAuthPresent" = "true"
        }
      }
    }]
  })
}
```

### 3. Service Control Policies (SCPs)

For multi-account setups:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Deny",
      "Action": [
        "ec2:RunInstances"
      ],
      "Resource": "arn:aws:ec2:*:*:instance/*",
      "Condition": {
        "StringNotEquals": {
          "ec2:InstanceType": [
            "t3.micro",
            "t3.small",
            "t3.medium"
          ]
        }
      }
    }
  ]
}
```

---

## Data Protection

### 1. Encryption at Rest

**RDS**:
```hcl
resource "aws_db_instance" "app" {
  identifier     = "app-db"
  engine         = "postgres"

  # Enable encryption
  storage_encrypted = true
  kms_key_id       = aws_kms_key.rds.arn

  # Automated backups
  backup_retention_period = 30
  backup_window          = "03:00-04:00"

  # Deletion protection
  deletion_protection = true

  # No public access
  publicly_accessible = false
}
```

**ElastiCache**:
```hcl
resource "aws_elasticache_replication_group" "app" {
  replication_group_id = "app-redis"

  # Encryption at rest
  at_rest_encryption_enabled = true
  kms_key_id                = aws_kms_key.redis.arn

  # Encryption in transit
  transit_encryption_enabled = true
  auth_token                = random_password.redis.result
}
```

**S3**:
```hcl
resource "aws_s3_bucket" "app" {
  bucket = "app-data"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app" {
  bucket = aws_s3_bucket.app.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.s3.arn
    }
  }
}

# Block public access
resource "aws_s3_bucket_public_access_block" "app" {
  bucket = aws_s3_bucket.app.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
```

### 2. Encryption in Transit

**ALB with HTTPS**:
```hcl
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS-1-2-2017-01"  # TLS 1.2+
  certificate_arn   = aws_acm_certificate.main.arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# Redirect HTTP to HTTPS
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}
```

### 3. Secrets Management

**AWS Secrets Manager**:
```hcl
resource "aws_secretsmanager_secret" "db_password" {
  name                    = "app/database/password"
  recovery_window_in_days = 30  # Prevent accidental deletion

  # Automatic rotation
  rotation_lambda_arn = aws_lambda_function.rotate_secret.arn
  rotation_rules {
    automatically_after_days = 30
  }
}

# Use in ECS task definition
resource "aws_ecs_task_definition" "app" {
  # ...

  container_definitions = jsonencode([{
    name = "app"

    secrets = [{
      name      = "DATABASE_PASSWORD"
      valueFrom = aws_secretsmanager_secret.db_password.arn
    }]
  }])
}
```

---

## Monitoring and Compliance

### 1. Enable CloudTrail

```hcl
resource "aws_cloudtrail" "main" {
  name                          = "account-trail"
  s3_bucket_name               = aws_s3_bucket.cloudtrail.id
  include_global_service_events = true
  is_multi_region_trail        = true
  enable_log_file_validation   = true  # Prevent tampering

  event_selector {
    read_write_type           = "All"
    include_management_events = true

    data_resource {
      type   = "AWS::S3::Object"
      values = ["arn:aws:s3:::*/"]
    }
  }
}
```

### 2. GuardDuty

```hcl
resource "aws_guardduty_detector" "main" {
  enable = true

  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = true
      }
    }
  }
}
```

### 3. AWS Config

```hcl
resource "aws_config_configuration_recorder" "main" {
  name     = "config-recorder"
  role_arn = aws_iam_role.config.arn

  recording_group {
    all_supported = true
    include_global_resource_types = true
  }
}

# Example compliance rule
resource "aws_config_config_rule" "encrypted_volumes" {
  name = "encrypted-volumes"

  source {
    owner             = "AWS"
    source_identifier = "ENCRYPTED_VOLUMES"
  }

  depends_on = [aws_config_configuration_recorder.main]
}
```

---

## Incident Response

### 1. Prepare

- Document incident response procedures
- Define roles and responsibilities
- Set up communication channels
- Practice with tabletop exercises

### 2. Detect

- CloudWatch alarms for anomalies
- GuardDuty findings
- VPC Flow Logs analysis
- CloudTrail unusual API calls

### 3. Respond

```bash
# Isolate compromised instance
aws ec2 modify-instance-attribute \
  --instance-id i-1234567890abcdef0 \
  --groups sg-forensics

# Create snapshot for forensics
aws ec2 create-snapshot \
  --volume-id vol-1234567890abcdef0 \
  --description "Forensic snapshot"

# Rotate compromised credentials
aws iam delete-access-key --access-key-id AKIAIOSFODNN7EXAMPLE
```

---

## Security Checklist

### Pre-Deployment

- [ ] No hardcoded credentials in code
- [ ] Secrets stored in Secrets Manager/Parameter Store
- [ ] Security scanning tools run (tfsec, checkov)
- [ ] Terraform state backend is encrypted
- [ ] IAM policies follow least privilege
- [ ] MFA enabled for AWS console access

### Network Security

- [ ] Resources in private subnets where possible
- [ ] Security groups are restrictive
- [ ] Network ACLs configured
- [ ] VPC Flow Logs enabled
- [ ] NAT Gateways in multiple AZs
- [ ] No public RDS/Redis instances

### Encryption

- [ ] RDS encryption at rest enabled
- [ ] ElastiCache encryption enabled
- [ ] S3 buckets encrypted
- [ ] EBS volumes encrypted
- [ ] ALB uses HTTPS with TLS 1.2+
- [ ] Secrets encrypted with KMS

### IAM

- [ ] Using IAM roles (not users) for applications
- [ ] Policies use specific resource ARNs
- [ ] No inline policies (use managed policies)
- [ ] Regular access reviews
- [ ] CloudTrail enabled for audit

### Monitoring

- [ ] CloudWatch alarms configured
- [ ] GuardDuty enabled
- [ ] AWS Config rules active
- [ ] Log retention policies set
- [ ] Automated alerting configured

### Compliance

- [ ] Resource tagging consistent
- [ ] Backup policies in place
- [ ] Disaster recovery plan documented
- [ ] Security patches automated
- [ ] Regular security audits scheduled

---

## Resources

- [AWS Well-Architected Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [CIS AWS Foundations Benchmark](https://www.cisecurity.org/benchmark/amazon_web_services)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [Terraform Security Best Practices](https://www.terraform.io/docs/cloud/guides/recommended-practices/part1.html)

---

**Remember**: Security is not a one-time task, but an ongoing process. Regular reviews and updates are essential!
