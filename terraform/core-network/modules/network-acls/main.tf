# Network ACLs - Additional layer of security at subnet level

# Public Subnet Network ACL
resource "aws_network_acl" "public" {
  vpc_id     = var.vpc_id
  subnet_ids = var.public_subnet_ids

  # Inbound rules for public subnets
  ingress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  ingress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  # Allow return traffic for outbound connections
  ingress {
    rule_no    = 120
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Allow UDP from Cloudflare QUIC server ports (for NAT Gateway responses)
  ingress {
    rule_no    = 121
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 7844
    to_port    = 8844
  }

  # Allow UDP return traffic to ephemeral ports (for NAT Gateway)
  ingress {
    rule_no    = 122
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Allow ICMP for troubleshooting (optional)
  dynamic "ingress" {
    for_each = var.allow_icmp ? [1] : []
    content {
      rule_no    = 130
      protocol   = "icmp"
      action     = "allow"
      cidr_block = "0.0.0.0/0"
      icmp_type  = -1
      icmp_code  = -1
    }
  }

  # SSH access (if bastion host)
  dynamic "ingress" {
    for_each = var.allow_ssh_to_public ? [1] : []
    content {
      rule_no    = 140
      protocol   = "tcp"
      action     = "allow"
      cidr_block = "0.0.0.0/0"
      from_port  = 22
      to_port    = 22
    }
  }

  # Outbound rules for public subnets
  egress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = var.app_port
    to_port    = var.app_port
  }

  egress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  egress {
    rule_no    = 120
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  # Allow ephemeral ports for return traffic
  egress {
    rule_no    = 130
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # DNS
  egress {
    rule_no    = 140
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 53
    to_port    = 53
  }

  # UDP for QUIC/Cloudflare tunnel (for NAT Gateway traffic)
  egress {
    rule_no    = 141
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 7844
    to_port    = 8844
  }

  # UDP ephemeral ports (for NAT Gateway outbound connections)
  egress {
    rule_no    = 142
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-public-nacl"
      Tier = "public"
    }
  )
}

# Private App Subnet Network ACL
resource "aws_network_acl" "private_app" {
  vpc_id     = var.vpc_id
  subnet_ids = var.private_app_subnet_ids

  # Inbound rules for private app subnets
  # Allow traffic from ALB (public subnets)
  ingress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = var.app_port
    to_port    = var.app_port
  }

  # Allow HTTP traffic on port 80 from VPC (including VPN clients)
  ingress {
    rule_no    = 105
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 80
    to_port    = 80
  }

  # Allow HTTPS traffic on port 443 from VPC (including VPN clients)
  ingress {
    rule_no    = 106
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 443
    to_port    = 443
  }

  # Allow HTTP traffic from additional VPN CIDRs (cross-VPC VPN access)
  dynamic "ingress" {
    for_each = var.additional_vpn_cidrs
    content {
      rule_no    = 115 + (ingress.key * 2)
      protocol   = "tcp"
      action     = "allow"
      cidr_block = ingress.value
      from_port  = 80
      to_port    = 80
    }
  }

  # Allow HTTPS traffic from additional VPN CIDRs (cross-VPC VPN access)
  dynamic "ingress" {
    for_each = var.additional_vpn_cidrs
    content {
      rule_no    = 116 + (ingress.key * 2)
      protocol   = "tcp"
      action     = "allow"
      cidr_block = ingress.value
      from_port  = 443
      to_port    = 443
    }
  }

  # Allow return traffic for outbound connections (TCP)
  ingress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Allow UDP from Cloudflare QUIC server ports (7844, 8844)
  # These are the ports Cloudflare uses to send responses
  ingress {
    rule_no    = 111
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 7844
    to_port    = 8844
  }

  # Allow UDP return traffic to ephemeral ports (for QUIC responses)
  # Already exists for TCP, adding UDP for stateless NACL
  ingress {
    rule_no    = 112
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # SSH from bastion (if enabled)
  dynamic "ingress" {
    for_each = var.enable_bastion_access ? [1] : []
    content {
      rule_no    = 120
      protocol   = "tcp"
      action     = "allow"
      cidr_block = var.vpc_cidr
      from_port  = 22
      to_port    = 22
    }
  }

  # Outbound rules for private app subnets
  # Database access - MySQL
  egress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 3306
    to_port    = 3306
  }

  # Database access - PostgreSQL
  egress {
    rule_no    = 101
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 5432
    to_port    = 5432
  }

  # Cache access
  egress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = var.cache_port
    to_port    = var.cache_port
  }

  # HTTPS for external API calls
  egress {
    rule_no    = 120
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  # HTTP for external API calls (if needed)
  dynamic "egress" {
    for_each = var.allow_http_outbound ? [1] : []
    content {
      rule_no    = 130
      protocol   = "tcp"
      action     = "allow"
      cidr_block = "0.0.0.0/0"
      from_port  = 80
      to_port    = 80
    }
  }

  # Ephemeral ports for return traffic
  egress {
    rule_no    = 140
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # DNS
  egress {
    rule_no    = 150
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 53
    to_port    = 53
  }

  # UDP for QUIC/Cloudflare tunnel (ports 7844, 8844, and fallback)
  egress {
    rule_no    = 160
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-private-app-nacl"
      Tier = "private-app"
    }
  )
}

# Private Database Subnet Network ACL
resource "aws_network_acl" "private_db" {
  vpc_id     = var.vpc_id
  subnet_ids = var.private_db_subnet_ids

  # Inbound rules for database subnets
  # Allow database access from app subnets only - MySQL
  ingress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 3306
    to_port    = 3306
  }

  # Allow database access from app subnets only - PostgreSQL
  ingress {
    rule_no    = 101
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 5432
    to_port    = 5432
  }

  # Allow PostgreSQL access from VPN clients (if VPN CIDR is provided)
  dynamic "ingress" {
    for_each = var.vpn_cidr != "" ? [1] : []
    content {
      rule_no    = 102
      protocol   = "tcp"
      action     = "allow"
      cidr_block = var.vpn_cidr
      from_port  = 5432
      to_port    = 5432
    }
  }

  # Allow MySQL access from VPN clients (if VPN CIDR is provided)
  dynamic "ingress" {
    for_each = var.vpn_cidr != "" ? [1] : []
    content {
      rule_no    = 103
      protocol   = "tcp"
      action     = "allow"
      cidr_block = var.vpn_cidr
      from_port  = 3306
      to_port    = 3306
    }
  }

  # Allow return traffic for outbound connections
  ingress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Outbound rules for database subnets
  # Allow HTTPS for updates and patches
  egress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  # Allow return traffic to app subnets
  egress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 1024
    to_port    = 65535
  }

  # Allow return traffic to VPN clients (PostgreSQL)
  dynamic "egress" {
    for_each = var.vpn_cidr != "" ? [1] : []
    content {
      rule_no    = 111
      protocol   = "tcp"
      action     = "allow"
      cidr_block = var.vpn_cidr
      from_port  = 5432
      to_port    = 5432
    }
  }

  # Allow return traffic to VPN clients (MySQL)
  dynamic "egress" {
    for_each = var.vpn_cidr != "" ? [1] : []
    content {
      rule_no    = 112
      protocol   = "tcp"
      action     = "allow"
      cidr_block = var.vpn_cidr
      from_port  = 3306
      to_port    = 3306
    }
  }

  # Allow ephemeral port responses to VPN clients
  dynamic "egress" {
    for_each = var.vpn_cidr != "" ? [1] : []
    content {
      rule_no    = 113
      protocol   = "tcp"
      action     = "allow"
      cidr_block = var.vpn_cidr
      from_port  = 1024
      to_port    = 65535
    }
  }

  # DNS
  egress {
    rule_no    = 120
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 53
    to_port    = 53
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-private-db-nacl"
      Tier = "private-db"
    }
  )
}

# Private Cache Subnet Network ACL
resource "aws_network_acl" "private_cache" {
  vpc_id     = var.vpc_id
  subnet_ids = var.private_cache_subnet_ids

  # Inbound rules for cache subnets
  # Allow cache access from app subnets only
  ingress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = var.cache_port
    to_port    = var.cache_port
  }

  # Allow return traffic for outbound connections
  ingress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Outbound rules for cache subnets
  # Allow HTTPS for updates
  egress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  # Allow return traffic to app subnets
  egress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    cidr_block = var.vpc_cidr
    from_port  = 1024
    to_port    = 65535
  }

  # DNS
  egress {
    rule_no    = 120
    protocol   = "udp"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 53
    to_port    = 53
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-private-cache-nacl"
      Tier = "private-cache"
    }
  )
}