# Application Load Balancer for WebApp Application
# Provides HTTPS access to the NestJS application and Bull Board monitoring

# Application Load Balancer
resource "aws_lb" "app" {
  name               = local.name_base
  internal           = true
  load_balancer_type = "application"
  security_groups    = [local.alb_security_group_id]
  subnets            = local.private_subnet_ids
  idle_timeout       = 300  # Increased from default 60s to handle long-running requests

  enable_deletion_protection = var.environment == "prod" ? var.enable_deletion_protection : false

  # Access logs (optional)
  dynamic "access_logs" {
    for_each = var.enable_alb_access_logs ? [1] : []
    content {
      bucket  = var.alb_access_logs_bucket
      prefix  = "webapp-${var.environment}"
      enabled = true
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-alb"
  })
}

# Target Group for main application
resource "aws_lb_target_group" "app" {
  name        = "${local.name_base}-app"
  port        = 3001
  protocol    = "HTTP"
  vpc_id      = local.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 10
    interval            = 30
    path                = "/api/v1/health"
    matcher             = "200"
    port                = "traffic-port"
    protocol            = "HTTP"
  }

  # Deregistration delay for graceful shutdown
  deregistration_delay = 30

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-app-tg"
  })
}

# Target Group for Bull Board monitoring (optional)
resource "aws_lb_target_group" "bull_board" {
  count = var.enable_bull_board_access ? 1 : 0

  name        = "${local.name_base}-bull-board"
  port        = 3001
  protocol    = "HTTP"
  vpc_id      = local.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 10
    interval            = 30
    path                = "/admin/queues"
    matcher             = "200,401"  # 401 is expected for authentication
    port                = "traffic-port"
    protocol            = "HTTP"
  }

  deregistration_delay = 30

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-bull-board-tg"
  })
}

# HTTP Listener (primary when no certificate)
resource "aws_lb_listener" "app" {
  load_balancer_arn = aws_lb.app.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = local.enable_https ? "redirect" : "forward"

    dynamic "redirect" {
      for_each = local.enable_https ? [1] : []
      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }

    dynamic "forward" {
      for_each = local.enable_https ? [] : [1]
      content {
        target_group {
          arn = aws_lb_target_group.app.arn
        }
      }
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-http-listener"
  })
}

# HTTPS Listener (only when certificate is provided)
resource "aws_lb_listener" "app_https" {
  count = local.enable_https ? 1 : 0

  load_balancer_arn = aws_lb.app.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = local.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-https-listener"
  })
}

# Listener Rule for Bull Board (if enabled)
resource "aws_lb_listener_rule" "bull_board" {
  count = var.enable_bull_board_access ? 1 : 0

  listener_arn = local.enable_https ? aws_lb_listener.app_https[0].arn : aws_lb_listener.app.arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  condition {
    path_pattern {
      values = ["/admin/queues*"]
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-bull-board-rule"
  })
}

# Listener Rule for API documentation (Swagger)
resource "aws_lb_listener_rule" "api_docs" {
  listener_arn = local.enable_https ? aws_lb_listener.app_https[0].arn : aws_lb_listener.app.arn
  priority     = 200

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  condition {
    path_pattern {
      values = ["/api/docs*"]
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-api-docs-rule"
  })
}

# Listener Rule for static assets (CSS, JS, images)
resource "aws_lb_listener_rule" "static_assets" {
  listener_arn = local.enable_https ? aws_lb_listener.app_https[0].arn : aws_lb_listener.app.arn
  priority     = 250

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  condition {
    path_pattern {
      values = ["/static/*", "*/static/*"]
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-static-assets-rule"
  })
}

# Listener Rule for health checks (always allow)
resource "aws_lb_listener_rule" "health_check" {
  listener_arn = local.enable_https ? aws_lb_listener.app_https[0].arn : aws_lb_listener.app.arn
  priority     = 300

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  condition {
    path_pattern {
      values = ["/api/health*"]
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-health-check-rule"
  })
}

# Use existing private Route53 Hosted Zone from core-network
data "aws_route53_zone" "private" {
  count = var.domain_name != "" && var.domain_name != "example.com" ? 1 : 0

  name         = "internal.example.com"
  private_zone = true
}

# Route53 Record for internal domain
resource "aws_route53_record" "app" {
  count = var.domain_name != "" && var.domain_name != "example.com" ? 1 : 0

  zone_id = data.aws_route53_zone.private[0].zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_lb.app.dns_name
    zone_id                = aws_lb.app.zone_id
    evaluate_target_health = true
  }
}

# CloudWatch Alarms for ALB monitoring
resource "aws_cloudwatch_metric_alarm" "alb_target_response_time" {
  alarm_name          = "${local.name_base}-alb-response-time"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = "120"
  statistic           = "Average"
  threshold           = "1"
  alarm_description   = "This metric monitors ALB target response time"
  alarm_actions       = []  # Add SNS topic ARN if you have alerting set up

  dimensions = {
    LoadBalancer = aws_lb.app.arn_suffix
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "alb_http_5xx_errors" {
  alarm_name          = "${local.name_base}-alb-5xx-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = "300"
  statistic           = "Sum"
  threshold           = "10"
  alarm_description   = "This metric monitors ALB 5XX errors"
  alarm_actions       = []  # Add SNS topic ARN if you have alerting set up

  dimensions = {
    LoadBalancer = aws_lb.app.arn_suffix
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "alb_unhealthy_targets" {
  alarm_name          = "${local.name_base}-alb-unhealthy-targets"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = "120"
  statistic           = "Average"
  threshold           = "0"
  alarm_description   = "This metric monitors unhealthy ALB targets"
  alarm_actions       = []  # Add SNS topic ARN if you have alerting set up

  dimensions = {
    TargetGroup  = aws_lb_target_group.app.arn_suffix
    LoadBalancer = aws_lb.app.arn_suffix
  }

  tags = local.common_tags
}
