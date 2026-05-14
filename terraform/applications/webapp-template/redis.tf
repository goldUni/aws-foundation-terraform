# ElastiCache Redis for WebApp Application
# Dual-purpose: Queue management (DB 0) and Application caching (DB 1)

# Redis subnet group using shared database subnets
resource "aws_elasticache_subnet_group" "webapp" {
  name       = "${lower(local.name_base)}-redis-subnet-group"
  subnet_ids = local.database_subnet_ids

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-redis-subnet-group"
  })
}

# Redis parameter group for optimal Bull/BullMQ and caching performance
resource "aws_elasticache_parameter_group" "webapp" {
  family = "redis7"
  name   = "${lower(local.name_base)}-redis-params"

  # Memory management for queue operations
  parameter {
    name  = "maxmemory-policy"
    value = "allkeys-lru"
  }

  # Optimize for Bull/BullMQ queue operations
  parameter {
    name  = "timeout"
    value = "300"
  }

  # Connection handling
  parameter {
    name  = "tcp-keepalive"
    value = "300"
  }

  # Note: 'save' parameter is deprecated in Redis 7.x
  # Persistence is now controlled at the replication group level

  # Notification settings for queue monitoring
  parameter {
    name  = "notify-keyspace-events"
    value = "Ex"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-redis-params"
  })
}

# Security group for Redis (if using specific security group for ElastiCache)
resource "aws_security_group" "redis" {
  name        = "${local.name_base}-redis-sg"
  description = "Security group for WebApp Redis cluster"
  vpc_id      = local.vpc_id

  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [local.app_security_group_id]
    description     = "Redis from application security group"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-redis-sg"
  })
}

# Redis replication group (cluster mode)
resource "aws_elasticache_replication_group" "redis" {
  replication_group_id         = "${lower(local.name_base)}-v2"
  description                  = "Redis cluster for WebApp application - queues and caching"

  # Redis configuration
  engine               = "redis"
  engine_version       = "7.0"
  node_type           = var.redis_node_type
  port                = 6379
  parameter_group_name = aws_elasticache_parameter_group.webapp.name

  # Multi-DB support (DB 0: queues, DB 1: cache)
  num_cache_clusters = var.redis_num_cache_nodes

  # Network and security
  subnet_group_name  = aws_elasticache_subnet_group.webapp.name
  security_group_ids = [aws_security_group.redis.id]

  # Encryption and security
  at_rest_encryption_enabled = true
  transit_encryption_enabled = false  # Disabled so application can manage auth
  # Application manages its own Redis authentication

  # Backup configuration
  snapshot_retention_limit = var.environment == "prod" ? 7 : 1
  snapshot_window         = var.redis_backup_window
  maintenance_window      = var.redis_maintenance_window

  # Monitoring and logging
  log_delivery_configuration {
    destination      = aws_cloudwatch_log_group.redis.name
    destination_type = "cloudwatch-logs"
    log_format      = "json"
    log_type        = "slow-log"
  }

  # Automatic failover for production
  automatic_failover_enabled = var.environment == "prod" ? true : false
  multi_az_enabled          = var.environment == "prod" ? true : false

  # Apply immediately for non-production environments
  apply_immediately = var.environment != "prod"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-redis"
    Type = "application-cache-queue"
  })

  lifecycle {
    create_before_destroy = false
  }
}

# Application manages its own Redis credentials and configuration

# CloudWatch Log Group for Redis
resource "aws_cloudwatch_log_group" "redis" {
  name              = "/elasticache/${local.name_base}/redis"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-redis-logs"
  })
}

# CloudWatch alarms for Redis monitoring
resource "aws_cloudwatch_metric_alarm" "redis_cpu_utilization" {
  alarm_name          = "${local.name_base}-redis-cpu-utilization"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ElastiCache"
  period              = "120"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "This metric monitors Redis CPU utilization"
  alarm_actions       = []  # Add SNS topic ARN if you have alerting set up

  dimensions = {
    CacheClusterId = aws_elasticache_replication_group.redis.replication_group_id
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "redis_memory_utilization" {
  alarm_name          = "${local.name_base}-redis-memory-utilization"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "DatabaseMemoryUsagePercentage"
  namespace           = "AWS/ElastiCache"
  period              = "120"
  statistic           = "Average"
  threshold           = "85"
  alarm_description   = "This metric monitors Redis memory utilization"
  alarm_actions       = []  # Add SNS topic ARN if you have alerting set up

  dimensions = {
    CacheClusterId = aws_elasticache_replication_group.redis.replication_group_id
  }

  tags = local.common_tags
}
