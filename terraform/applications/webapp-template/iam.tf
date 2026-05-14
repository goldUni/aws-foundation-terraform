# IAM Roles and Policies for WebApp Application
# ECS execution and task roles with necessary permissions

# ECS Execution Role (for starting tasks and pulling images)
resource "aws_iam_role" "ecs_execution_role" {
  name = "${local.name_base}-ecs-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-ecs-execution-role"
    Type = "ecs-execution-role"
  })
}

# ECS Task Role (for application runtime permissions)
resource "aws_iam_role" "ecs_task_role" {
  name = "${local.name_base}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-ecs-task-role"
    Type = "ecs-task-role"
  })
}

# Basic ECS execution policies
resource "aws_iam_role_policy_attachment" "ecs_execution_policy" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# CloudWatch logs policy for ECS execution role
resource "aws_iam_role_policy_attachment" "ecs_execution_logs_policy" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchLogsFullAccess"
}

# Secrets Manager access for ECS execution role (to pull secrets during container start)
resource "aws_iam_policy" "ecs_execution_secrets_access" {
  name = "${local.name_base}-ecs-execution-secrets-policy"
  description = "Allow ECS execution role to access WebApp application secrets"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          # Application manages its own secrets - wildcard access to app namespace
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:${var.environment}/${local.application_name}/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:example/${var.environment}/${local.application_name}/*",
          # Cross-environment access for shared secrets
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:staging/${local.application_name}/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/example-app/email-service",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/other-services",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/oauth-credentials",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/content-discovery/content-discovery",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/prod/webapp/ai-credentials/ai-services",
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = [
          module.app_security.effective_secrets_kms_key_arn,
          module.app_security.effective_database_kms_key_arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}/${var.environment}/${local.application_name}/*"
        ]
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ecs_execution_secrets_access" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = aws_iam_policy.ecs_execution_secrets_access.arn
}

# Task role policies for application runtime
resource "aws_iam_policy" "ecs_task_secrets_access" {
  name = "${local.name_base}-ecs-task-secrets-policy"
  description = "Allow ECS task to access WebApp application secrets and services"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # Secrets Manager access - application manages its own secrets
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          # Environment-specific secrets
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:${var.environment}/${local.application_name}/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:example/${var.environment}/${local.application_name}/*",
          # Cross-environment access for shared secrets
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:staging/${local.application_name}/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/example-app/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/content-discovery/*",
          "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:prod/webapp/prod/webapp/ai-credentials/*",
        ]
      },
      # KMS access for decryption
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = [
          module.app_security.effective_secrets_kms_key_arn,
          module.app_security.effective_database_kms_key_arn
        ]
      },
      # Parameter Store access
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}/${var.environment}/${local.application_name}/*"
        ]
      },
      # S3 access for file storage
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket",
          "s3:GetObjectVersion"
        ]
        Resource = [
          aws_s3_bucket.app_storage.arn,
          "${aws_s3_bucket.app_storage.arn}/*"
        ]
      },
      # CloudWatch logs for application logging
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams",
          "logs:DescribeLogGroups"
        ]
        Resource = [
          aws_cloudwatch_log_group.app.arn,
          "${aws_cloudwatch_log_group.app.arn}:*",
          aws_cloudwatch_log_group.queue_worker.arn,
          "${aws_cloudwatch_log_group.queue_worker.arn}:*"
        ]
      },
      # SES for email sending (allows any verified SES identity)
      {
        Effect = "Allow"
        Action = [
          "ses:SendEmail",
          "ses:SendRawEmail"
        ]
        Resource = "*"
      },
      # SES for monitoring and quota checking (no from address condition needed)
      {
        Effect = "Allow"
        Action = [
          "ses:GetSendQuota",
          "ses:GetSendStatistics"
        ]
        Resource = "*"
      },
      # CloudWatch metrics for custom application metrics
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "cloudwatch:namespace" = "WebApp/${var.environment}"
          }
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ecs_task_secrets_access" {
  role       = aws_iam_role.ecs_task_role.name
  policy_arn = aws_iam_policy.ecs_task_secrets_access.arn
}

# Additional policy for Bull/BullMQ queue monitoring
resource "aws_iam_policy" "queue_monitoring_access" {
  name = "${local.name_base}-queue-monitoring-policy"
  description = "Allow access to ElastiCache for queue monitoring and management"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "elasticache:DescribeReplicationGroups",
          "elasticache:DescribeCacheClusters",
          "elasticache:DescribeCacheNodes"
        ]
        Resource = [
          aws_elasticache_replication_group.redis.arn
        ]
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "queue_monitoring_access" {
  role       = aws_iam_role.ecs_task_role.name
  policy_arn = aws_iam_policy.queue_monitoring_access.arn
}

# Policy for accessing ECR repositories (for CI/CD deployments)
resource "aws_iam_policy" "ecr_access" {
  name = "${local.name_base}-ecr-access-policy"
  description = "Allow access to ECR repository for WebApp application"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        Resource = [
          data.terraform_remote_state.shared_services.outputs.ecr_application_repository_arns["webapp"]
        ]
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ecr_access" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = aws_iam_policy.ecr_access.arn
}

# Application Security module IAM policy attachment
resource "aws_iam_role_policy_attachment" "app_security_policy" {
  role       = aws_iam_role.ecs_task_role.name
  policy_arn = module.app_security.secrets_access_policy_arn
}

# Optional: CodeDeploy service role (for blue/green deployments)
resource "aws_iam_role" "codedeploy_service_role" {
  count = var.enable_blue_green_deployments ? 1 : 0

  name = "${local.name_base}-codedeploy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "codedeploy.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-codedeploy-service-role"
    Type = "codedeploy-service-role"
  })
}

resource "aws_iam_role_policy_attachment" "codedeploy_service_policy" {
  count = var.enable_blue_green_deployments ? 1 : 0

  role       = aws_iam_role.codedeploy_service_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/AWSCodeDeployRoleForECS"
}
