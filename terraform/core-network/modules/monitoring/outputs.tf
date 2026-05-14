output "dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value       = var.enable_cloudwatch_dashboard ? "https://console.aws.amazon.com/cloudwatch/home?region=${var.region}#dashboards:name=${aws_cloudwatch_dashboard.network[0].dashboard_name}" : null
}

output "config_recorder_name" {
  description = "Name of the AWS Config recorder"
  value       = var.enable_aws_config ? aws_config_configuration_recorder.main[0].name : null
}

output "config_bucket_name" {
  description = "Name of the S3 bucket for AWS Config"
  value       = var.enable_aws_config ? aws_s3_bucket.config[0].id : null
}

output "config_role_arn" {
  description = "ARN of the IAM role for AWS Config"
  value       = var.enable_aws_config ? aws_iam_role.config[0].arn : null
}