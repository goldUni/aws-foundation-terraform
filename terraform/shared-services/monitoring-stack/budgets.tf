# AWS Budgets for Cost Monitoring

# Cost Budget with Alerts
resource "aws_budgets_budget" "monthly_cost" {
  count = var.enable_cost_monitoring ? 1 : 0

  name         = "${var.project_name}-${var.environment}-monthly-budget"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_limit)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"
  time_period_start = "2024-01-01_00:00"

  cost_filter {
    name = "TagKeyValue"
    values = [
      "Environment$${var.environment}",
      "Project$${var.project_name}"
    ]
  }

  # Alert when 80% of budget is reached (only if emails are configured)
  dynamic "notification" {
    for_each = length(var.critical_alert_emails) > 0 ? [1] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                 = var.budget_alert_threshold
      threshold_type            = "PERCENTAGE"
      notification_type         = "ACTUAL"
      subscriber_email_addresses = var.critical_alert_emails
    }
  }

  # Alert when forecasted to exceed 100% (only if emails are configured)
  dynamic "notification" {
    for_each = length(var.critical_alert_emails) > 0 ? [1] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                 = 100
      threshold_type            = "PERCENTAGE"
      notification_type          = "FORECASTED"
      subscriber_email_addresses = var.critical_alert_emails
    }
  }
}

# Service-specific budgets for detailed tracking
resource "aws_budgets_budget" "service_budgets" {
  for_each = var.enable_cost_monitoring ? toset([
    "Amazon Elastic Compute Cloud - Compute",
    "Amazon Relational Database Service",
    "Amazon Simple Storage Service",
    "Amazon Elastic Load Balancing"
  ]) : []

  name         = "${var.project_name}-${var.environment}-${replace(lower(each.key), " ", "-")}-budget"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_limit * 0.3) # 30% of total budget per major service
  limit_unit   = "USD"
  time_unit    = "MONTHLY"
  time_period_start = "2024-01-01_00:00"

  cost_filter {
    name = "Service"
    values = [each.key]
  }

  cost_filter {
    name = "TagKeyValue"
    values = [
      "Environment$${var.environment}",
      "Project$${var.project_name}"
    ]
  }

  # Alert when 80% of budget is reached (only if emails are configured)
  dynamic "notification" {
    for_each = length(var.warning_alert_emails) > 0 ? [1] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                 = 80
      threshold_type            = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.warning_alert_emails
    }
  }
}

# Usage budget for EC2 instances
resource "aws_budgets_budget" "ec2_usage" {
  count = var.enable_cost_monitoring ? 1 : 0

  name        = "${var.project_name}-${var.environment}-ec2-usage"
  budget_type = "USAGE"
  limit_amount = "100" # 100 hours
  limit_unit   = "Hrs"
  time_unit    = "MONTHLY"
  time_period_start = "2024-01-01_00:00"

  cost_filter {
    name = "UsageType"
    values = ["BoxUsage:t3.medium", "BoxUsage:t3.small", "BoxUsage:t3.micro"]
  }

  cost_filter {
    name = "TagKeyValue"
    values = [
      "Environment$${var.environment}",
      "Project$${var.project_name}"
    ]
  }

  # Alert when 80% of budget is reached (only if emails are configured)
  dynamic "notification" {
    for_each = length(var.warning_alert_emails) > 0 ? [1] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                 = 80
      threshold_type            = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.warning_alert_emails
    }
  }
}
