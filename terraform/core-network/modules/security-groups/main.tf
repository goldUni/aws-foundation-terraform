# ALB Security Group - Enhanced with security best practices
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-${var.environment}-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = var.vpc_id

  # HTTP ingress - Only from within VPC
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow HTTP from VPC internal network"
  }

  # HTTPS ingress - Only from within VPC
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow HTTPS from VPC internal network"
  }

  # Optional: CloudFront origins (if using CloudFront)
  dynamic "ingress" {
    for_each = var.enable_cloudfront_access ? [1] : []
    content {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = data.aws_ip_ranges.cloudfront.cidr_blocks
      description = "Allow HTTPS from CloudFront"
    }
  }

  # Optional: Health check from specific monitoring IPs
  dynamic "ingress" {
    for_each = var.health_check_cidrs
    content {
      from_port   = var.health_check_port
      to_port     = var.health_check_port
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "Health check from monitoring systems"
    }
  }

  # Allow VPN access to ALB (only if VPN CIDR is provided)
  dynamic "ingress" {
    for_each = var.vpn_cidr_block != "" ? [1] : []
    content {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = [var.vpn_cidr_block]
      description = "Allow HTTP from VPN clients"
    }
  }

  dynamic "ingress" {
    for_each = var.vpn_cidr_block != "" ? [1] : []
    content {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = [var.vpn_cidr_block]
      description = "Allow HTTPS from VPN clients"
    }
  }

  # Allow additional VPN CIDR access (for cross-VPC VPN access)
  dynamic "ingress" {
    for_each = var.additional_vpn_cidrs
    content {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "Allow HTTP from cross-VPC VPN clients"
    }
  }

  dynamic "ingress" {
    for_each = var.additional_vpn_cidrs
    content {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "Allow HTTPS from cross-VPC VPN clients"
    }
  }

  # Allow access from specific security groups (e.g., Cloudflare Tunnel)
  dynamic "ingress" {
    for_each = var.allowed_security_group_ids
    content {
      from_port       = 80
      to_port         = 80
      protocol        = "tcp"
      security_groups = [ingress.value]
      description     = "Allow HTTP from authorized security groups"
    }
  }

  dynamic "ingress" {
    for_each = var.allowed_security_group_ids
    content {
      from_port       = 443
      to_port         = 443
      protocol        = "tcp"
      security_groups = [ingress.value]
      description     = "Allow HTTPS from authorized security groups"
    }
  }

  # Restrictive egress - only to application subnets
  egress {
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = var.private_app_subnet_cidrs
    description = "Allow outbound to application servers only"
  }

  # Additional egress for ECS tasks on port 3000
  egress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = var.private_app_subnet_cidrs
    description = "Allow outbound to ECS tasks on port 3000"
  }

  # Additional egress for forward application on port 3001
  egress {
    from_port   = 3001
    to_port     = 3001
    protocol    = "tcp"
    cidr_blocks = var.private_app_subnet_cidrs
    description = "Allow outbound to forward application on port 3001"
  }

  # Additional egress for insposting application on port 3002
  egress {
    from_port   = 3002
    to_port     = 3002
    protocol    = "tcp"
    cidr_blocks = var.private_app_subnet_cidrs
    description = "Allow outbound to insposting application on port 3002"
  }

  # Additional egress for pgAdmin on port 5050
  egress {
    from_port   = 5050
    to_port     = 5050
    protocol    = "tcp"
    cidr_blocks = var.private_app_subnet_cidrs
    description = "Allow outbound to pgAdmin on port 5050"
  }

  # Allow HTTPS for certificate validation and API calls
  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS for certificate validation and AWS API calls"
  }

  # Allow DNS resolution
  egress {
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "DNS resolution"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-alb-sg"
      Type = "load-balancer"
      Tier = "public"
    }
  )
}

# Data source for CloudFront IP ranges
data "aws_ip_ranges" "cloudfront" {
  services = ["cloudfront"]
}

# Application Security Group
resource "aws_security_group" "app" {
  name        = "${var.project_name}-${var.environment}-app-sg"
  description = "Security group for application servers"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "Allow traffic from ALB"
  }

  # Additional ingress for ECS tasks on port 3000
  ingress {
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "Allow traffic from ALB on port 3000"
  }

  # Additional ingress for forward application on port 3001
  ingress {
    from_port       = 3001
    to_port         = 3001
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "Allow traffic from ALB on port 3001"
  }

  # Additional ingress for insposting application on port 3002
  ingress {
    from_port       = 3002
    to_port         = 3002
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "Allow traffic from ALB on port 3002"
  }

  # Additional ingress for pgAdmin on port 5050
  ingress {
    from_port       = 5050
    to_port         = 5050
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "Allow traffic from ALB on port 5050"
  }

  # Allow container-to-container communication for Service Discovery
  # This enables apps to call each other directly (e.g., Insposting -> Forward)
  ingress {
    from_port   = 3001
    to_port     = 3001
    protocol    = "tcp"
    self        = true
    description = "Allow container-to-container traffic on port 3001 (Forward API)"
  }

  ingress {
    from_port   = 3002
    to_port     = 3002
    protocol    = "tcp"
    self        = true
    description = "Allow container-to-container traffic on port 3002 (Insposting API)"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-app-sg"
    }
  )
}

# Database Security Group
resource "aws_security_group" "database" {
  name        = "${var.project_name}-${var.environment}-db-sg"
  description = "Security group for database servers"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.db_ports
    content {
      from_port       = ingress.value
      to_port         = ingress.value
      protocol        = "tcp"
      security_groups = [aws_security_group.app.id]
      description     = "Allow traffic from application servers on port ${ingress.value}"
    }
  }

  # Allow PostgreSQL access from pgadmin and application CIDR ranges
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["10.98.11.0/24", "10.98.21.0/24"]
    description = "Allow PostgreSQL access from pgadmin and application subnets"
  }



  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic for updates"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-db-sg"
    }
  )
}

# Cache Security Group
resource "aws_security_group" "cache" {
  name        = "${var.project_name}-${var.environment}-cache-sg"
  description = "Security group for cache servers (ElastiCache/Redis)"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = var.cache_port
    to_port         = var.cache_port
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
    description     = "Allow traffic from application servers"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-cache-sg"
    }
  )
}

# Bastion Security Group (Optional)
resource "aws_security_group" "bastion" {
  count = var.create_bastion_sg ? 1 : 0

  name        = "${var.project_name}-${var.environment}-bastion-sg"
  description = "Security group for bastion host"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.bastion_allowed_cidrs
    content {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "Allow SSH from specific IPs"
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-bastion-sg"
    }
  )
}

# Allow bastion to connect to app servers if bastion is created
resource "aws_security_group_rule" "app_from_bastion" {
  count = var.create_bastion_sg ? 1 : 0

  type                     = "ingress"
  from_port                = 22
  to_port                  = 22
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.bastion[0].id
  security_group_id        = aws_security_group.app.id
  description              = "Allow SSH from bastion host"
}

# Separate security group rules to avoid circular dependencies
# These allow app containers to call other services' ALBs

# Allow app containers to call ALBs on HTTP
resource "aws_security_group_rule" "alb_from_app_http" {
  type                     = "ingress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.app.id
  security_group_id        = aws_security_group.alb.id
  description              = "Allow HTTP from application containers (for inter-service calls like Forward to Influxeed)"
}

# Allow app containers to call ALBs on HTTPS
resource "aws_security_group_rule" "alb_from_app_https" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.app.id
  security_group_id        = aws_security_group.alb.id
  description              = "Allow HTTPS from application containers (for inter-service calls like Forward to Influxeed)"
}