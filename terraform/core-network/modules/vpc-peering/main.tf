# VPC Peering Module
# Creates VPC peering connections between dev VPC and other environment VPCs
# to enable VPN access across environments

# VPC Peering Connection
resource "aws_vpc_peering_connection" "peer" {
  for_each = {
    for vpc in var.peer_vpcs :
    vpc.environment => vpc
  }

  vpc_id      = var.vpc_id
  peer_vpc_id = each.value.vpc_id
  auto_accept = true  # Auto-accept since both VPCs are in same account/region

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-to-${each.value.environment}"
      Side        = "Requester"
      Environment = var.environment
      PeerEnv     = each.value.environment
    }
  )
}

# Route table entries in requester VPC (dev) PRIVATE route tables to peer VPCs (staging/prod)
resource "aws_route" "requester_private_to_peer" {
  for_each = {
    for entry in flatten([
      for vpc in var.peer_vpcs : [
        for rt_id in var.private_route_table_ids : {
          key                   = "${vpc.environment}-private-${rt_id}"
          route_table_id        = rt_id
          destination_cidr      = vpc.vpc_cidr
          peering_connection_id = vpc.environment
          environment           = vpc.environment
        }
      ]
    ]) : entry.key => entry
  }

  route_table_id            = each.value.route_table_id
  destination_cidr_block    = each.value.destination_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peer[each.value.peering_connection_id].id
}

# Route table entries in requester VPC (dev) PUBLIC route tables to peer VPCs (staging/prod)
# Required for VPN endpoint in public subnets to route return traffic from peered VPCs
resource "aws_route" "requester_public_to_peer" {
  for_each = {
    for entry in flatten([
      for vpc in var.peer_vpcs : [
        for rt_id in var.public_route_table_ids : {
          key                   = "${vpc.environment}-public-${rt_id}"
          route_table_id        = rt_id
          destination_cidr      = vpc.vpc_cidr
          peering_connection_id = vpc.environment
          environment           = vpc.environment
        }
      ]
    ]) : entry.key => entry
  }

  route_table_id            = each.value.route_table_id
  destination_cidr_block    = each.value.destination_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peer[each.value.peering_connection_id].id
}

# Route table entries in peer VPCs (staging/prod) back to requester VPC (dev)
resource "aws_route" "peer_to_requester" {
  for_each = {
    for entry in flatten([
      for vpc in var.peer_vpcs : [
        for rt_id in vpc.private_route_table_ids : {
          key                 = "${vpc.environment}-${rt_id}"
          route_table_id      = rt_id
          destination_cidr    = var.vpc_cidr
          peering_connection_id = vpc.environment
          environment         = vpc.environment
        }
      ]
    ]) : entry.key => entry
  }

  route_table_id            = each.value.route_table_id
  destination_cidr_block    = each.value.destination_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peer[each.value.peering_connection_id].id
}
