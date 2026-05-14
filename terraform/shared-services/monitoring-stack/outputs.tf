# Outputs for Shared Monitoring Stack Module

# SNS Topics
output "critical_alerts_topic_arn" {
  description = "ARN of the critical alerts SNS topic"
  value       = aws_sns_topic.critical_alerts.arn
}

output "warning_alerts_topic_arn" {
  description = "ARN of the warning alerts SNS topic"
  value       = aws_sns_topic.warning_alerts.arn
}

output "info_alerts_topic_arn" {
  description = "ARN of the info alerts SNS topic"
  value       = aws_sns_topic.info_alerts.arn
}

output "all_alert_topics" {
  description = "Map of all alert topic ARNs by severity"
  value = {
    critical = aws_sns_topic.critical_alerts.arn
    warning  = aws_sns_topic.warning_alerts.arn
    info     = aws_sns_topic.info_alerts.arn
  }
}

# CloudWatch Dashboard
output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.infrastructure.dashboard_name
}

output "dashboard_url" {
  description = "URL to access the CloudWatch dashboard"
  value       = "https://${var.region}.console.aws.amazon.com/cloudwatch/home?region=${var.region}#dashboards:name=${aws_cloudwatch_dashboard.infrastructure.dashboard_name}"
}

# Log Groups
output "log_group_names" {
  description = "Names of created CloudWatch log groups"
  value = {
    for key, lg in aws_cloudwatch_log_group.infrastructure : key => lg.name
  }
}

output "log_group_arns" {
  description = "ARNs of created CloudWatch log groups"
  value = {
    for key, lg in aws_cloudwatch_log_group.infrastructure : key => lg.arn
  }
}

# Metric Filters
output "error_metric_names" {
  description = "Names of error count metrics"
  value = {
    for key, mf in aws_cloudwatch_log_metric_filter.application_errors : key => mf.name
  }
}

# AWS Config (if enabled)
output "config_recorder_name" {
  description = "Name of the AWS Config recorder (if enabled)"
  value       = var.enable_aws_config ? aws_config_configuration_recorder.infrastructure[0].name : null
}

output "config_delivery_channel_name" {
  description = "Name of the AWS Config delivery channel (if enabled)"
  value       = var.enable_aws_config ? aws_config_delivery_channel.infrastructure[0].name : null
}

output "config_s3_bucket_name" {
  description = "Name of the S3 bucket for AWS Config (if enabled)"
  value       = var.enable_aws_config ? aws_s3_bucket.config[0].bucket : null
}

# Event Bridge Rules
output "infrastructure_events_rule_arn" {
  description = "ARN of the infrastructure events EventBridge rule"
  value       = aws_cloudwatch_event_rule.infrastructure_events.arn
}

# Quick Reference Information
output "monitoring_resources" {
  description = "Summary of all monitoring resources created"
  value = {
    sns_topics = {
      critical = aws_sns_topic.critical_alerts.name
      warning  = aws_sns_topic.warning_alerts.name
      info     = aws_sns_topic.info_alerts.name
    }
    dashboard = aws_cloudwatch_dashboard.infrastructure.dashboard_name
    log_groups = [for lg in aws_cloudwatch_log_group.infrastructure : lg.name]
    config_enabled = var.enable_aws_config
  }
}

# Integration Information for Applications
output "application_integration" {
  description = "Information applications need to integrate with monitoring"
  value = {
    log_groups = {
      applications    = "/example/${var.environment}/applications"
      infrastructure  = "/example/${var.environment}/infrastructure"
      security       = "/example/${var.environment}/security"
      access_logs    = "/example/${var.environment}/access-logs"
    }
    alert_topics = {
      critical = aws_sns_topic.critical_alerts.arn
      warning  = aws_sns_topic.warning_alerts.arn
      info     = aws_sns_topic.info_alerts.arn
    }
    metric_namespace = "Example/Applications"
  }
}
