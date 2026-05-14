output "db_instance_id" {
  description = "ID of the RDS instance"
  value       = aws_db_instance.shared.id
}

output "db_instance_arn" {
  description = "ARN of the RDS instance"
  value       = aws_db_instance.shared.arn
}

output "db_instance_endpoint" {
  description = "Connection endpoint for the RDS instance"
  value       = aws_db_instance.shared.endpoint
}

output "db_instance_address" {
  description = "Address of the RDS instance"
  value       = aws_db_instance.shared.address
}

output "db_instance_port" {
  description = "Port of the RDS instance"
  value       = aws_db_instance.shared.port
}

output "db_instance_name" {
  description = "Database name"
  value       = aws_db_instance.shared.db_name
}

output "db_security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.shared_rds.id
}

output "master_secret_arn" {
  description = "ARN of the Secrets Manager secret containing master credentials"
  value       = aws_secretsmanager_secret.db_password.arn
}

output "app_database_secret_arns" {
  description = "ARNs of Secrets Manager secrets for application databases"
  value       = {
    for k, v in aws_secretsmanager_secret.app_db_credentials : k => v.arn
  }
}

output "cloudwatch_log_group" {
  description = "Name of the CloudWatch log group for RDS logs"
  value       = aws_cloudwatch_log_group.rds.name
}

output "connection_string_template" {
  description = "Template for PostgreSQL connection string"
  value       = "postgresql://USERNAME:PASSWORD@${aws_db_instance.shared.address}:${aws_db_instance.shared.port}/DATABASE"
}

output "parameter_group_name" {
  description = "Name of the DB parameter group"
  value       = aws_db_parameter_group.shared.name
}
