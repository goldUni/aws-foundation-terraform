# ECS Service Configuration for WebApp Application
# NestJS application with Bull/BullMQ queue processing

# CloudWatch Log Group for application logs
resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${local.name_base}"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-logs"
  })
}

# CloudWatch Log Group for queue worker logs
resource "aws_cloudwatch_log_group" "queue_worker" {
  name              = "/ecs/${local.name_base}-queue-worker"
  retention_in_days = var.log_retention_days

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-queue-worker-logs"
  })
}

# ECS Task Definition for main application
resource "aws_ecs_task_definition" "app" {
  family                   = local.name_base
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.ecs_execution_role.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name  = "webapp-app"
      image = "${data.terraform_remote_state.shared_services.outputs.ecr_application_repository_urls["webapp"]}:${var.container_image_tag}"

      portMappings = [
        {
          containerPort = 3001
          protocol      = "tcp"
          name          = "http"
        }
      ]

      environment = [
        {
          name  = "NODE_ENV"
          value = var.environment
        },
        {
          name  = "AWS_REGION"
          value = var.aws_region
        }
        # Application manages its own configuration through .env files and AWS Secrets Manager
      ]

      secrets = []
      # Application manages its own secrets through AWS Secrets Manager SDK

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.app.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        # command     = ["CMD-SHELL", "curl -f http://localhost:3001/api/health || exit 1"]
        command     = ["CMD-SHELL", "wget --no-verbose --tries=1 --spider http://localhost:3001/api/v1/health || exit 1"]
        interval    = 30
        timeout     = 10
        retries     = 3
        startPeriod = 120
      }

      essential = true
    }
  ])

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-task-definition"
  })
}

# ECS Task Definition for queue workers (optional separate service)
resource "aws_ecs_task_definition" "queue_worker" {
  count = var.enable_separate_queue_workers ? 1 : 0

  family                   = "${local.name_base}-queue-worker"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.queue_worker_cpu
  memory                   = var.queue_worker_memory
  execution_role_arn       = aws_iam_role.ecs_execution_role.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name  = "webapp-queue-worker"
      image = "${data.terraform_remote_state.shared_services.outputs.ecr_application_repository_urls["webapp"]}:${var.container_image_tag}"

      # No port mappings for queue workers

      environment = [
        {
          name  = "NODE_ENV"
          value = var.environment == "prod" ? "production" : "development"
        },
        {
          name  = "WORKER_MODE"
          value = "true"
        },
        {
          name  = "AWS_REGION"
          value = var.aws_region
        },
        {
          name  = "LOG_LEVEL"
          value = var.log_level
        },
        {
          name  = "S3_BUCKET"
          value = aws_s3_bucket.app_storage.bucket
        },
        {
          name  = "REDIS_HOST"
          value = aws_elasticache_replication_group.redis.primary_endpoint_address
        },
        {
          name  = "REDIS_PORT"
          value = tostring(aws_elasticache_replication_group.redis.port)
        },
        {
          name  = "REDIS_TLS"
          value = "true"
        },
        {
          name  = "QUEUE_CONCURRENCY"
          value = tostring(var.queue_worker_concurrency)
        },
        {
          name  = "CONTENT_GENERATION_MODEL"
          value = var.default_ai_model
        },
        # Database connection details
        {
          name  = "DB_HOST"
          value = aws_db_instance.webapp.endpoint
        },
        {
          name  = "DB_PORT"
          value = "5432"
        },
        {
          name  = "DB_DATABASE"
          value = var.db_name
        }
      ]

      secrets = []
      # Queue worker also uses application's own secret management

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.queue_worker.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "worker"
        }
      }

      essential = true
    }
  ])

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-queue-worker-task-definition"
  })
}

# ECS Service for main application
resource "aws_ecs_service" "app" {
  name            = local.name_base
  cluster         = local.ecs_cluster_id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = local.private_subnet_ids
    security_groups  = [local.app_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = "webapp-app"
    container_port   = 3001
  }

  # Service Discovery - enables direct container-to-container communication
  dynamic "service_registries" {
    for_each = local.service_discovery_namespace_id != null ? [1] : []
    content {
      registry_arn = aws_service_discovery_service.webapp[0].arn
    }
  }

  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 100

  # Enable ECS managed tags and propagation for better resource tracking
  enable_ecs_managed_tags = true
  propagate_tags         = "SERVICE"

  # Enable deployment circuit breaker for automatic rollback
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  depends_on = [
    aws_lb_listener.app,
    aws_iam_role_policy_attachment.ecs_execution_secrets_access,
    aws_iam_role_policy_attachment.ecs_task_secrets_access
  ]

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-service"
  })
}

# ECS Service for queue workers (optional)
resource "aws_ecs_service" "queue_worker" {
  count = var.enable_separate_queue_workers ? 1 : 0

  name            = "${local.name_base}-queue-worker"
  cluster         = local.ecs_cluster_id
  task_definition = aws_ecs_task_definition.queue_worker[0].arn
  desired_count   = var.queue_worker_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = local.private_subnet_ids
    security_groups  = [local.app_security_group_id]
    assign_public_ip = false
  }

  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 50

  # Enable ECS managed tags and propagation for better resource tracking
  enable_ecs_managed_tags = true
  propagate_tags         = "SERVICE"

  # Enable deployment circuit breaker for automatic rollback
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  depends_on = [
    aws_iam_role_policy_attachment.ecs_execution_secrets_access,
    aws_iam_role_policy_attachment.ecs_task_secrets_access
  ]

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-queue-worker-service"
  })
}

# Auto Scaling Target for main application
resource "aws_appautoscaling_target" "ecs_target" {
  max_capacity       = var.max_capacity
  min_capacity       = var.min_capacity
  resource_id        = "service/${local.ecs_cluster_name}/${aws_ecs_service.app.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-autoscaling-target"
  })
}

# Auto Scaling Policy - CPU based
resource "aws_appautoscaling_policy" "ecs_cpu_policy" {
  name               = "${local.name_base}-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ecs_target.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs_target.scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs_target.service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = var.cpu_target_value
    scale_in_cooldown  = 300
    scale_out_cooldown = 300
  }
}

# Auto Scaling Policy - Memory based
resource "aws_appautoscaling_policy" "ecs_memory_policy" {
  name               = "${local.name_base}-memory-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ecs_target.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs_target.scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs_target.service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }
    target_value       = var.memory_target_value
    scale_in_cooldown  = 300
    scale_out_cooldown = 300
  }
}

# Auto Scaling Target for queue workers (if enabled)
resource "aws_appautoscaling_target" "queue_worker_target" {
  count = var.enable_separate_queue_workers ? 1 : 0

  max_capacity       = var.queue_worker_max_capacity
  min_capacity       = var.queue_worker_min_capacity
  resource_id        = "service/${local.ecs_cluster_name}/${aws_ecs_service.queue_worker[0].name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-queue-worker-autoscaling-target"
  })
}
