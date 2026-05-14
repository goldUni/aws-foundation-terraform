# Shared RDS Database Example
# This example demonstrates how to create a shared RDS database that multiple applications can use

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

# Reference the core infrastructure using remote state
data "terraform_remote_state" "core" {
  backend = "s3"
  config = {
    bucket = "your-terraform-state-bucket"
    key    = "core-infrastructure/terraform.tfstate"
    region = "us-east-1"
  }
}

locals {
  vpc_id               = data.terraform_remote_state.core.outputs.vpc_id
  db_subnet_group_name = data.terraform_remote_state.core.outputs.db_subnet_group_name
  app_subnet_cidrs     = data.terraform_remote_state.core.outputs.subnet_cidrs.private_app
}

# Generate secure password
resource "random_password" "master" {
  length  = 32
  special = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Store password in AWS Secrets Manager
resource "aws_secretsmanager_secret" "db_password" {
  name_recovery_window_in_days = 7
  description                  = "Master password for ${var.db_identifier} RDS instance"

  tags = merge(var.tags, {
    Name = "${var.db_identifier}-password"
  })
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id = aws_secretsmanager_secret.db_password.id
  secret_string = jsonencode({
    username = var.master_username
    password = random_password.master.result
    engine   = "postgres"
    host     = aws_db_instance.shared.address
    port     = aws_db_instance.shared.port
    dbname   = aws_db_instance.shared.db_name
  })
}

# Security group for shared RDS
resource "aws_security_group" "shared_rds" {
  name_prefix = "${var.db_identifier}-rds-"
  description = "Security group for shared RDS database ${var.db_identifier}"
  vpc_id      = local.vpc_id

  # Allow PostgreSQL from app subnets
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = local.app_subnet_cidrs
    description = "Allow PostgreSQL from application subnets"
  }

  # Allow from specific security groups (applications will add their SGs here)
  dynamic "ingress" {
    for_each = var.allowed_security_groups
    content {
      from_port       = 5432
      to_port         = 5432
      protocol        = "tcp"
      security_groups = [ingress.value]
      description     = "Allow PostgreSQL from authorized security group"
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }

  tags = merge(var.tags, {
    Name = "${var.db_identifier}-rds-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# RDS Subnet Group (using core infrastructure subnet group)
# If you need a custom subnet group, uncomment below:
# resource "aws_db_subnet_group" "shared" {
#   name       = "${var.db_identifier}-subnet-group"
#   subnet_ids = data.terraform_remote_state.core.outputs.subnet_ids.private_db
#
#   tags = merge(var.tags, {
#     Name = "${var.db_identifier}-subnet-group"
#   })
# }

# Parameter Group for PostgreSQL
resource "aws_db_parameter_group" "shared" {
  name_prefix = "${var.db_identifier}-"
  family      = "postgres${split(".", var.engine_version)[0]}"
  description = "Parameter group for ${var.db_identifier}"

  parameter {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements"
  }

  parameter {
    name  = "log_statement"
    value = "all"
  }

  parameter {
    name  = "log_min_duration_statement"
    value = "1000" # Log queries taking more than 1 second
  }

  tags = merge(var.tags, {
    Name = "${var.db_identifier}-parameter-group"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# RDS Instance
resource "aws_db_instance" "shared" {
  identifier = var.db_identifier

  # Engine configuration
  engine               = "postgres"
  engine_version       = var.engine_version
  instance_class       = var.instance_class

  # Storage configuration
  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_encrypted     = true
  kms_key_id           = var.kms_key_id
  storage_type         = "gp3"
  iops                 = var.iops

  # Database configuration
  db_name  = var.initial_database
  username = var.master_username
  password = random_password.master.result
  port     = 5432

  # Network configuration
  db_subnet_group_name   = local.db_subnet_group_name
  vpc_security_group_ids = [aws_security_group.shared_rds.id]
  publicly_accessible    = false

  # Backup configuration
  backup_retention_period  = var.backup_retention_period
  backup_window           = var.backup_window
  maintenance_window      = var.maintenance_window
  copy_tags_to_snapshot   = true
  delete_automated_backups = true

  # High availability
  multi_az = var.multi_az

  # Monitoring
  enabled_cloudwatch_logs_exports = ["postgresql"]
  performance_insights_enabled    = var.performance_insights_enabled
  performance_insights_retention_period = var.performance_insights_enabled ? 7 : null
  monitoring_interval            = var.monitoring_interval
  monitoring_role_arn           = var.monitoring_interval > 0 ? aws_iam_role.rds_monitoring[0].arn : null

  # Other settings
  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  deletion_protection       = var.deletion_protection
  skip_final_snapshot      = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.db_identifier}-final-snapshot-${formatdate("YYYY-MM-DD-HHmmss", timestamp())}"

  # Parameter group
  parameter_group_name = aws_db_parameter_group.shared.name

  tags = merge(var.tags, {
    Name = var.db_identifier
  })

  depends_on = [
    aws_cloudwatch_log_group.rds
  ]
}

# CloudWatch Log Group for RDS logs
resource "aws_cloudwatch_log_group" "rds" {
  name              = "/aws/rds/instance/${var.db_identifier}/postgresql"
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name = "${var.db_identifier}-logs"
  })
}

# IAM role for enhanced monitoring (if enabled)
resource "aws_iam_role" "rds_monitoring" {
  count = var.monitoring_interval > 0 ? 1 : 0

  name_prefix = "${var.db_identifier}-monitoring-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  count = var.monitoring_interval > 0 ? 1 : 0

  role       = aws_iam_role.rds_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

# Create additional databases and users for applications
resource "null_resource" "create_app_databases" {
  for_each = var.application_databases

  provisioner "local-exec" {
    command = <<-EOT
      export PGPASSWORD='${random_password.master.result}'
      psql -h ${aws_db_instance.shared.address} \
           -U ${var.master_username} \
           -d ${aws_db_instance.shared.db_name} \
           -c "CREATE DATABASE ${each.key};"

      psql -h ${aws_db_instance.shared.address} \
           -U ${var.master_username} \
           -d ${aws_db_instance.shared.db_name} \
           -c "CREATE USER ${each.value.username} WITH PASSWORD '${each.value.password}';"

      psql -h ${aws_db_instance.shared.address} \
           -U ${var.master_username} \
           -d ${aws_db_instance.shared.db_name} \
           -c "GRANT ALL PRIVILEGES ON DATABASE ${each.key} TO ${each.value.username};"
    EOT
  }

  depends_on = [aws_db_instance.shared]
}

# Store application database credentials in Secrets Manager
resource "aws_secretsmanager_secret" "app_db_credentials" {
  for_each = var.application_databases

  name_recovery_window_in_days = 7
  description                  = "Database credentials for ${each.key} application"

  tags = merge(var.tags, {
    Name        = "${var.db_identifier}-${each.key}-credentials"
    Application = each.key
  })
}

resource "aws_secretsmanager_secret_version" "app_db_credentials" {
  for_each = var.application_databases

  secret_id = aws_secretsmanager_secret.app_db_credentials[each.key].id
  secret_string = jsonencode({
    username = each.value.username
    password = each.value.password
    engine   = "postgres"
    host     = aws_db_instance.shared.address
    port     = aws_db_instance.shared.port
    dbname   = each.key
  })
}

# CloudWatch Alarms
resource "aws_cloudwatch_metric_alarm" "database_cpu" {
  alarm_name          = "${var.db_identifier}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = var.alarm_cpu_threshold
  alarm_description   = "This metric monitors RDS CPU utilization"
  alarm_actions       = var.alarm_sns_topic_arn != "" ? [var.alarm_sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.shared.id
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "database_storage" {
  alarm_name          = "${var.db_identifier}-low-storage"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = var.alarm_free_storage_threshold
  alarm_description   = "This metric monitors RDS free storage"
  alarm_actions       = var.alarm_sns_topic_arn != "" ? [var.alarm_sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.shared.id
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "database_connections" {
  alarm_name          = "${var.db_identifier}-high-connections"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = var.alarm_connections_threshold
  alarm_description   = "This metric monitors RDS connection count"
  alarm_actions       = var.alarm_sns_topic_arn != "" ? [var.alarm_sns_topic_arn] : []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.shared.id
  }

  tags = var.tags
}
