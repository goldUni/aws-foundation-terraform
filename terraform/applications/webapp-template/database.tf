# RDS PostgreSQL Database for WebApp Application
# Optimized for NestJS/TypeORM with JSON operations and high concurrency

# Random password for database admin (if not using secrets manager rotation)
resource "random_password" "db_password" {
  length  = 32
  special = true
  # Exclude characters that RDS doesn't allow: /, @, ", and space
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# DB subnet group using shared database subnets
resource "aws_db_subnet_group" "webapp" {
  name       = "${lower(local.name_base)}-db-subnet-group"
  subnet_ids = local.database_subnet_ids

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-db-subnet-group"
  })
}

# DB parameter group for PostgreSQL optimization (NestJS/TypeORM focused)
resource "aws_db_parameter_group" "webapp" {
  family = "postgres15"
  name   = "${lower(local.name_base)}-params"

  # Logging configuration
  parameter {
    name         = "log_statement"
    value        = var.environment == "prod" ? "ddl" : "all"
    apply_method = "immediate"
  }

  parameter {
    name         = "log_min_duration_statement"
    value        = var.environment == "prod" ? "5000" : "1000"
    apply_method = "immediate"
  }

  # Performance monitoring
  parameter {
    name         = "shared_preload_libraries"
    value        = "pg_stat_statements"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "track_activity_query_size"
    value        = "2048"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "pg_stat_statements.track"
    value        = "all"
    apply_method = "immediate"
  }

  # Connection and memory settings optimized for NestJS
  parameter {
    name         = "max_connections"
    value        = var.environment == "prod" ? "200" : "100"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "shared_buffers"
    value        = "{DBInstanceClassMemory/4}"
    apply_method = "pending-reboot"
  }

  # JSON operations optimization (for NestJS JSON columns)
  parameter {
    name         = "work_mem"
    value        = "16384"  # 16MB in KB
    apply_method = "immediate"
  }

  parameter {
    name         = "maintenance_work_mem"
    value        = "262144"  # 256MB in KB
    apply_method = "immediate"
  }

  # Connection pooling optimization
  parameter {
    name         = "tcp_keepalives_idle"
    value        = "600"
    apply_method = "immediate"
  }

  parameter {
    name         = "tcp_keepalives_interval"
    value        = "30"
    apply_method = "immediate"
  }

  parameter {
    name         = "tcp_keepalives_count"
    value        = "3"
    apply_method = "immediate"
  }

  # Checkpoint and WAL settings for high write workloads
  parameter {
    name         = "checkpoint_completion_target"
    value        = "0.9"
    apply_method = "immediate"
  }

  parameter {
    name         = "wal_buffers"
    value        = "-1"  # Let PostgreSQL automatically size based on shared_buffers
    apply_method = "pending-reboot"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-db-params"
  })
}

# RDS instance
resource "aws_db_instance" "webapp" {
  identifier = lower(local.name_base)

  # Engine configuration
  engine         = "postgres"
  engine_version = "15.14"
  instance_class = var.db_instance_class

  # Storage configuration
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = var.db_max_allocated_storage
  storage_type         = "gp3"
  storage_encrypted    = true
  kms_key_id          = module.app_security.effective_database_kms_key_arn

  # Database configuration
  db_name  = var.db_name
  username = var.db_username
  password = random_password.db_password.result

  # Network configuration
  db_subnet_group_name   = aws_db_subnet_group.webapp.name
  vpc_security_group_ids = [local.database_security_group_id]
  publicly_accessible    = false

  # Parameter and option groups
  parameter_group_name = aws_db_parameter_group.webapp.name

  # Backup configuration
  backup_retention_period = var.backup_retention_period
  backup_window          = var.backup_window
  maintenance_window     = var.maintenance_window
  copy_tags_to_snapshot  = true
  skip_final_snapshot    = var.environment != "prod"
  final_snapshot_identifier = var.environment == "prod" ? "${lower(local.name_base)}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}" : null

  # Multi-AZ configuration
  multi_az = var.enable_multi_az

  # Monitoring configuration
  monitoring_interval = 60
  monitoring_role_arn = aws_iam_role.rds_monitoring.arn
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]

  # Performance insights
  performance_insights_enabled = true
  performance_insights_kms_key_id = module.app_security.effective_database_kms_key_arn
  performance_insights_retention_period = var.environment == "prod" ? 731 : 7

  # Deletion protection
  deletion_protection = var.enable_deletion_protection

  # Auto minor version upgrade
  auto_minor_version_upgrade = false

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-db"
  })
}

# Enhanced monitoring IAM role for RDS
resource "aws_iam_role" "rds_monitoring" {
  name = "${local.name_base}-rds-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      },
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

# Note: Database connection URL not needed - WebApp uses individual DB parameters

# Application manages its own database credentials and user setup
