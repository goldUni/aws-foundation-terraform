# Shared ECS Cluster for Example Applications
# This cluster can be used by multiple applications while maintaining isolation at the service level

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

}

# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Note: Core network state is accessed via remote state in the main shared-services module

locals {
  cluster_name = "${var.project_name}-${var.environment}-shared-cluster"

  common_tags = merge(var.tags, {
    Component   = "shared-ecs-cluster"
    Environment = var.environment
    ManagedBy   = "terraform"
  })
}

# CloudWatch Log Group for ECS Container Insights - conditionally created
resource "aws_cloudwatch_log_group" "ecs_cluster" {
  count = var.enable_container_insights ? 0 : 0  # Disabled - log group exists

  name              = "/aws/ecs/cluster/${local.cluster_name}"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "${local.cluster_name}-logs"
  })
}

# ECS Cluster
resource "aws_ecs_cluster" "shared" {
  name = local.cluster_name

  # Enable Container Insights
  setting {
    name  = "containerInsights"
    value = var.enable_container_insights ? "enabled" : "disabled"
  }

  # Configuration block for cluster-level settings
  configuration {
    # Enable execute command for debugging
    execute_command_configuration {
      logging = "DEFAULT"
    }
  }

  tags = merge(local.common_tags, {
    Name = local.cluster_name
  })
}

# Capacity Providers - Fargate and Fargate Spot
resource "aws_ecs_cluster_capacity_providers" "shared" {
  cluster_name = aws_ecs_cluster.shared.name

  capacity_providers = var.enable_fargate_spot ? ["FARGATE", "FARGATE_SPOT"] : ["FARGATE"]

  # Default capacity provider strategy
  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight           = var.fargate_weight
  }

  dynamic "default_capacity_provider_strategy" {
    for_each = var.enable_fargate_spot ? [1] : []
    content {
      capacity_provider = "FARGATE_SPOT"
      weight           = var.fargate_spot_weight
    }
  }
}

# CloudWatch Alarms for cluster monitoring
resource "aws_cloudwatch_metric_alarm" "cluster_cpu_high" {
  count = var.enable_cluster_alarms ? 1 : 0

  alarm_name          = "${local.cluster_name}-cpu-utilization-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = "300"
  statistic           = "Average"
  threshold           = var.cpu_alarm_threshold
  alarm_description   = "This metric monitors ECS cluster CPU utilization"
  alarm_actions       = var.alarm_sns_topic_arn != "" ? [var.alarm_sns_topic_arn] : []

  dimensions = {
    ClusterName = aws_ecs_cluster.shared.name
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "cluster_memory_high" {
  count = var.enable_cluster_alarms ? 1 : 0

  alarm_name          = "${local.cluster_name}-memory-utilization-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = "300"
  statistic           = "Average"
  threshold           = var.memory_alarm_threshold
  alarm_description   = "This metric monitors ECS cluster memory utilization"
  alarm_actions       = var.alarm_sns_topic_arn != "" ? [var.alarm_sns_topic_arn] : []

  dimensions = {
    ClusterName = aws_ecs_cluster.shared.name
  }

  tags = local.common_tags
}

# Service Discovery Namespace for internal service communication
resource "aws_service_discovery_private_dns_namespace" "shared" {
  count = var.enable_service_discovery ? 1 : 0

  name = "${var.environment}.${var.project_name}.local"
  vpc  = var.vpc_id

  description = "Service discovery namespace for ${var.environment} environment"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-servicediscovery"
  })
}

# IAM Role for ECS Task Execution (shared across applications)
resource "aws_iam_role" "ecs_task_execution_role" {
  name_prefix = "${var.project_name}-${var.environment}-ecs-task-execution-"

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

  tags = local.common_tags
}

# Attach the managed policy for ECS task execution
resource "aws_iam_role_policy_attachment" "ecs_task_execution_role_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Additional policy for Secrets Manager and Parameter Store access
resource "aws_iam_role_policy" "ecs_task_execution_additional" {
  name_prefix = "ecs-task-execution-additional-"
  role        = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          "arn:aws:secretsmanager:${var.region}:*:secret:${var.project_name}/${var.environment}/*",
          "arn:aws:ssm:${var.region}:*:parameter/${var.project_name}/${var.environment}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt"
        ]
        Resource = [
          "arn:aws:kms:${var.region}:*:key/*"
        ]
        Condition = {
          StringEquals = {
            "kms:ViaService" = [
              "secretsmanager.${var.region}.amazonaws.com",
              "ssm.${var.region}.amazonaws.com"
            ]
          }
        }
      }
    ]
  })
}

# Security group for ECS services (default, can be extended by applications)
resource "aws_security_group" "ecs_tasks" {
  name_prefix = "${local.cluster_name}-tasks-"
  description = "Default security group for ECS tasks in shared cluster"
  vpc_id      = var.vpc_id

  # Allow outbound internet access
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  # Allow communication within the same security group
  ingress {
    from_port = 0
    to_port   = 0
    protocol  = "-1"
    self      = true
    description = "Allow communication within security group"
  }

  tags = merge(local.common_tags, {
    Name = "${local.cluster_name}-tasks-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}
