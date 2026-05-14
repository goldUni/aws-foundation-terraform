# Shared Monitoring Stack for Example Infrastructure
# Provides centralized monitoring, logging, and alerting capabilities

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

}

locals {
  common_tags = merge(var.tags, {
    Component   = "shared-monitoring-stack"
    Environment = var.environment
    ManagedBy   = "terraform"
  })
}

# SNS Topic for Critical Alerts
resource "aws_sns_topic" "critical_alerts" {
  name = "${var.project_name}-${var.environment}-critical-alerts"

  tags = merge(local.common_tags, {
    Name     = "${var.project_name}-${var.environment}-critical-alerts"
    Severity = "critical"
  })
}

# SNS Topic for Warning Alerts
resource "aws_sns_topic" "warning_alerts" {
  name = "${var.project_name}-${var.environment}-warning-alerts"

  tags = merge(local.common_tags, {
    Name     = "${var.project_name}-${var.environment}-warning-alerts"
    Severity = "warning"
  })
}

# SNS Topic for Info Alerts
resource "aws_sns_topic" "info_alerts" {
  name = "${var.project_name}-${var.environment}-info-alerts"

  tags = merge(local.common_tags, {
    Name     = "${var.project_name}-${var.environment}-info-alerts"
    Severity = "info"
  })
}

# Email subscriptions for alerts
resource "aws_sns_topic_subscription" "critical_email" {
  for_each = toset(var.critical_alert_emails)

  topic_arn = aws_sns_topic.critical_alerts.arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_sns_topic_subscription" "warning_email" {
  for_each = toset(var.warning_alert_emails)

  topic_arn = aws_sns_topic.warning_alerts.arn
  protocol  = "email"
  endpoint  = each.value
}

# Slack webhook subscriptions if provided
resource "aws_sns_topic_subscription" "critical_slack" {
  count = var.slack_webhook_url != "" ? 1 : 0

  topic_arn = aws_sns_topic.critical_alerts.arn
  protocol  = "https"
  endpoint  = var.slack_webhook_url
}

# Central CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "infrastructure" {
  dashboard_name = "${var.project_name}-${var.environment}-infrastructure"

  dashboard_body = jsonencode({
    widgets = [
      # ECS Cluster Overview
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", "${var.project_name}-${var.environment}-shared-cluster"],
            [".", "MemoryUtilization", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.region
          title   = "ECS Cluster Resource Utilization"
          period  = 300
        }
      },

      # RDS Performance (if using shared RDS)
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = var.enable_rds_monitoring ? [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.rds_instance_identifier],
            [".", "DatabaseConnections", ".", "."],
            [".", "FreeStorageSpace", ".", "."]
          ] : []
          view    = "timeSeries"
          stacked = false
          region  = var.region
          title   = "RDS Performance Metrics"
          period  = 300
        }
      },

      # Application Load Balancer Metrics
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", "app/${var.project_name}-${var.environment}/*"],
            [".", "TargetResponseTime", ".", "."],
            [".", "HTTPCode_Target_4XX_Count", ".", "."],
            [".", "HTTPCode_Target_5XX_Count", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.region
          title   = "Load Balancer Performance"
          period  = 300
        }
      },

      # Cost and Billing Widget
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/Billing", "EstimatedCharges", "Currency", "USD"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1" # Billing metrics only available in us-east-1
          title   = "Estimated AWS Charges"
          period  = 86400 # Daily
        }
      }
    ]
  })
}

# CloudWatch Log Groups for centralized logging
resource "aws_cloudwatch_log_group" "infrastructure" {
  for_each = toset(var.log_groups)

  name              = "/example/${var.environment}/${each.key}"
  retention_in_days = var.log_retention_days

  lifecycle {
    ignore_changes = [name, retention_in_days, tags]
    prevent_destroy = true
  }

  tags = merge(local.common_tags, {
    Name    = "/example/${var.environment}/${each.key}"
    LogType = each.key
  })
}

# Metric filters for application errors
resource "aws_cloudwatch_log_metric_filter" "application_errors" {
  for_each = var.enable_error_monitoring ? toset(var.log_groups) : []

  name           = "${each.key}-error-count"
  pattern        = "[timestamp, request_id, \"ERROR\"]"
  log_group_name = aws_cloudwatch_log_group.infrastructure[each.key].name

  metric_transformation {
    name      = "${each.key}ErrorCount"
    namespace = "Example/Applications"
    value     = "1"
  }
}

# CloudWatch Alarms for Infrastructure
resource "aws_cloudwatch_metric_alarm" "high_error_rate" {
  for_each = var.enable_error_monitoring ? toset(var.log_groups) : []

  alarm_name          = "${var.project_name}-${var.environment}-${each.key}-high-error-rate"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "${each.key}ErrorCount"
  namespace           = "Example/Applications"
  period              = "300"
  statistic           = "Sum"
  threshold           = var.error_rate_threshold
  alarm_description   = "This metric monitors error rate for ${each.key}"
  alarm_actions       = [aws_sns_topic.critical_alerts.arn]
  ok_actions          = [aws_sns_topic.info_alerts.arn]

  tags = local.common_tags
}

# AWS Config for compliance monitoring
resource "aws_config_configuration_recorder" "infrastructure" {
  count = var.enable_aws_config ? 1 : 0

  name     = "${var.project_name}-${var.environment}-config-recorder"
  role_arn = aws_iam_role.config[0].arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "infrastructure" {
  count = var.enable_aws_config ? 1 : 0

  name           = "${var.project_name}-${var.environment}-config-delivery"
  s3_bucket_name = aws_s3_bucket.config[0].bucket
}

# S3 bucket for AWS Config
resource "aws_s3_bucket" "config" {
  count = var.enable_aws_config ? 1 : 0

  bucket        = "${var.project_name}-${var.environment}-aws-config-${random_id.config_bucket[0].hex}"
  force_destroy = var.environment != "prod"

  tags = merge(local.common_tags, {
    Name    = "${var.project_name}-${var.environment}-config"
    Purpose = "aws-config-delivery"
  })
}

resource "random_id" "config_bucket" {
  count = var.enable_aws_config ? 1 : 0

  byte_length = 4
}

resource "aws_s3_bucket_versioning" "config" {
  count = var.enable_aws_config ? 1 : 0

  bucket = aws_s3_bucket.config[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "config" {
  count = var.enable_aws_config ? 1 : 0

  bucket = aws_s3_bucket.config[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# IAM role for AWS Config
resource "aws_iam_role" "config" {
  count = var.enable_aws_config ? 1 : 0

  name_prefix = "${var.project_name}-${var.environment}-config-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "config" {
  count = var.enable_aws_config ? 1 : 0

  role       = aws_iam_role.config[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

# Custom metric for application health checks
resource "aws_cloudwatch_metric_alarm" "application_health" {
  for_each = toset(var.health_check_urls)

  alarm_name          = "${var.project_name}-${var.environment}-${replace(each.key, "/[^a-zA-Z0-9]/", "-")}-health-check"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "HealthCheck"
  namespace           = "Example/Applications"
  period              = "300"
  statistic           = "Maximum"
  threshold           = "1"
  alarm_description   = "Application health check failed for ${each.key}"
  alarm_actions       = [aws_sns_topic.critical_alerts.arn]
  ok_actions          = [aws_sns_topic.info_alerts.arn]

  tags = local.common_tags
}

# EventBridge rules for infrastructure events
resource "aws_cloudwatch_event_rule" "infrastructure_events" {
  name_prefix = "${var.project_name}-infrastructure-events-"
  description = "Capture infrastructure events for monitoring"

  event_pattern = jsonencode({
    source      = ["aws.ecs", "aws.rds", "aws.elasticloadbalancing"]
    detail-type = [
      "ECS Task State Change",
      "RDS DB Instance Event",
      "ELB Application Load Balancer State Change"
    ]
  })

  tags = local.common_tags
}

resource "aws_cloudwatch_event_target" "sns" {
  rule      = aws_cloudwatch_event_rule.infrastructure_events.name
  target_id = "SendToSNS"
  arn       = aws_sns_topic.warning_alerts.arn
}
