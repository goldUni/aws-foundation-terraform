# AWS Client VPN Module for Core Network

# Generate self-signed certificates for VPN
resource "tls_private_key" "ca" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem = tls_private_key.ca.private_key_pem

  subject {
    common_name  = "vpn.${var.project_name}.local"
    organization = var.project_name
  }

  validity_period_hours = 87600 # 10 years

  is_ca_certificate = true

  allowed_uses = [
    "cert_signing",
    "key_encipherment",
    "digital_signature",
  ]
}

# Server certificate
resource "tls_private_key" "server" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "server" {
  private_key_pem = tls_private_key.server.private_key_pem

  subject {
    common_name  = "server.vpn.${var.project_name}.local"
    organization = var.project_name
  }
}

resource "tls_locally_signed_cert" "server" {
  cert_request_pem   = tls_cert_request.server.cert_request_pem
  ca_private_key_pem = tls_private_key.ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca.cert_pem

  validity_period_hours = 43800 # 5 years

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}

# Client certificate
resource "tls_private_key" "client" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "client" {
  private_key_pem = tls_private_key.client.private_key_pem

  subject {
    common_name  = "client.vpn.${var.project_name}.local"
    organization = var.project_name
  }
}

resource "tls_locally_signed_cert" "client" {
  cert_request_pem   = tls_cert_request.client.cert_request_pem
  ca_private_key_pem = tls_private_key.ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca.cert_pem

  validity_period_hours = 43800 # 5 years

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "client_auth",
  ]
}

# Import certificates to ACM
resource "aws_acm_certificate" "vpn_server" {
  certificate_body  = tls_locally_signed_cert.server.cert_pem
  private_key       = tls_private_key.server.private_key_pem
  certificate_chain = tls_self_signed_cert.ca.cert_pem

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-vpn-server-cert"
    }
  )
}

resource "aws_acm_certificate" "vpn_client" {
  certificate_body  = tls_locally_signed_cert.client.cert_pem
  private_key       = tls_private_key.client.private_key_pem
  certificate_chain = tls_self_signed_cert.ca.cert_pem

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-vpn-client-cert"
    }
  )
}

# CloudWatch Log Group for VPN
resource "aws_cloudwatch_log_group" "vpn" {
  name              = "/aws/clientvpn/${var.project_name}-${var.environment}"
  retention_in_days = var.log_retention_days

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-vpn-logs"
    }
  )
}

resource "aws_cloudwatch_log_stream" "vpn" {
  name           = "vpn-connection-logs"
  log_group_name = aws_cloudwatch_log_group.vpn.name
}

# Security group for VPN endpoint
resource "aws_security_group" "vpn_endpoint" {
  name_prefix = "${var.project_name}-${var.environment}-vpn-endpoint-"
  description = "Security group for Client VPN endpoint"
  vpc_id      = var.vpc_id

  # Allow all traffic within VPC
  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow all TCP traffic from VPC"
  }

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "udp"
    cidr_blocks = [var.vpc_cidr]
    description = "Allow all UDP traffic from VPC"
  }

  # Allow traffic from VPN clients
  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [var.vpn_cidr_block]
    description = "Allow all TCP traffic from VPN clients"
  }

  # Allow traffic from peered VPCs (for return traffic from cross-VPC resources)
  dynamic "ingress" {
    for_each = var.enable_cross_vpc_access ? var.additional_vpc_associations : []
    content {
      from_port   = 0
      to_port     = 65535
      protocol    = "tcp"
      cidr_blocks = [ingress.value.vpc_cidr]
      description = "Allow TCP from ${ingress.value.environment} VPC for cross-VPC VPN access"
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
      Name = "${var.project_name}-${var.environment}-vpn-endpoint-sg"
    }
  )
}

# Client VPN Endpoint
resource "aws_ec2_client_vpn_endpoint" "main" {
  description            = "${var.project_name}-${var.environment} Client VPN"
  server_certificate_arn = aws_acm_certificate.vpn_server.arn
  client_cidr_block      = var.vpn_cidr_block
  split_tunnel           = var.split_tunnel
  dns_servers            = var.dns_servers
  security_group_ids     = [aws_security_group.vpn_endpoint.id]

  authentication_options {
    type                       = "certificate-authentication"
    root_certificate_chain_arn = aws_acm_certificate.vpn_client.arn
  }

  connection_log_options {
    enabled               = true
    cloudwatch_log_group  = aws_cloudwatch_log_group.vpn.name
    cloudwatch_log_stream = aws_cloudwatch_log_stream.vpn.name
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-vpn-endpoint"
    }
  )
}

# Associate VPN endpoint with subnets
resource "aws_ec2_client_vpn_network_association" "main" {
  count                  = length(var.subnet_ids)
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  subnet_id              = var.subnet_ids[count.index]
}

# Additional routes for database subnet access
resource "aws_ec2_client_vpn_route" "database_routes" {
  count                  = var.enable_database_access ? length(var.database_subnet_cidrs) : 0
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  destination_cidr_block = var.database_subnet_cidrs[count.index]
  target_vpc_subnet_id   = var.subnet_ids[count.index % length(var.subnet_ids)]  # Distribute across associated subnets
  description            = "Route to database subnet ${var.database_subnet_cidrs[count.index]}"
  
  depends_on = [aws_ec2_client_vpn_network_association.main]
}

# Authorization rule to allow access to VPC
resource "aws_ec2_client_vpn_authorization_rule" "vpc_access" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  target_network_cidr    = var.vpc_cidr
  authorize_all_groups   = true
  description            = "Allow access to VPC"

  depends_on = [aws_ec2_client_vpn_network_association.main]

  timeouts {
    create = "20m"
    delete = "10m"
  }
}

# Cross-VPC Access: Authorization rules and routes for additional VPCs
# Note: VPC Peering is required between this VPC and the target VPCs for traffic to flow
# The VPN can only associate subnets from its own VPC, but can route to peered VPCs

# Authorization rules for additional VPCs
resource "aws_ec2_client_vpn_authorization_rule" "additional_vpc_access" {
  for_each = var.enable_cross_vpc_access ? {
    for vpc in var.additional_vpc_associations :
    vpc.environment => vpc
  } : {}

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  target_network_cidr    = each.value.vpc_cidr
  authorize_all_groups   = true
  description            = "Allow access to ${each.value.environment} VPC"

  depends_on = [aws_ec2_client_vpn_network_association.main]

  timeouts {
    create = "20m"
    delete = "10m"
  }
}

# Routes for additional VPCs - routes via dev VPC subnets (requires VPC peering)
# Create one route per VPC per associated subnet for redundancy
resource "aws_ec2_client_vpn_route" "additional_vpc_routes" {
  for_each = var.enable_cross_vpc_access ? {
    for entry in flatten([
      for vpc in var.additional_vpc_associations : [
        for subnet_idx, subnet_id in var.subnet_ids : {
          key         = "${vpc.environment}-${subnet_id}"
          vpc_cidr    = vpc.vpc_cidr
          environment = vpc.environment
          subnet_id   = subnet_id
        }
      ]
    ]) : entry.key => entry
  } : {}

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  destination_cidr_block = each.value.vpc_cidr
  target_vpc_subnet_id   = each.value.subnet_id  # Create route via each associated subnet
  description            = "Route to ${each.value.environment} VPC (via VPC peering)"

  depends_on = [aws_ec2_client_vpn_network_association.main]
}

# Authorization rule to allow internet access (if needed)
resource "aws_ec2_client_vpn_authorization_rule" "internet_access" {
  count                  = var.enable_internet_access ? 1 : 0
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  target_network_cidr    = "0.0.0.0/0"
  authorize_all_groups   = true
  description            = "Allow internet access through VPN"
  
  depends_on = [aws_ec2_client_vpn_network_association.main]
  
  timeouts {
    create = "20m"
    delete = "10m"
  }
}

# Generate client configuration file
resource "local_file" "vpn_client_config" {
  filename = "${path.module}/vpn-client-config-${var.environment}.ovpn"
  content = templatefile("${path.module}/templates/vpn-client-config.ovpn.tpl", {
    endpoint_dns  = aws_ec2_client_vpn_endpoint.main.dns_name
    ca_cert       = tls_self_signed_cert.ca.cert_pem
    client_cert   = tls_locally_signed_cert.client.cert_pem
    client_key    = tls_private_key.client.private_key_pem
  })
  
  file_permission = "0600"
}