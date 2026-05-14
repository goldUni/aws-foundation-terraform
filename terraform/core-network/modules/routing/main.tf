# Dedicated Routing Module - Better separation of concerns

# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-public-rt"
      Tier = "public"
    }
  )
}

# Public Routes
resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = var.internet_gateway_id
}

resource "aws_route" "public_ipv6" {
  count = var.enable_ipv6 ? 1 : 0

  route_table_id              = aws_route_table.public.id
  destination_ipv6_cidr_block = "::/0"
  gateway_id                  = var.internet_gateway_id
}

# Public Route Table Associations
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_ids)

  subnet_id      = var.public_subnet_ids[count.index]
  route_table_id = aws_route_table.public.id
}

# Private Route Tables (one per AZ for HA, or single for cost optimization)
resource "aws_route_table" "private" {
  count = var.single_nat_gateway ? 1 : length(var.availability_zones)

  vpc_id = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = var.single_nat_gateway ? "${var.project_name}-${var.environment}-private-rt" : "${var.project_name}-${var.environment}-private-rt-${var.availability_zones[count.index]}"
      Tier = "private"
      AZ   = var.single_nat_gateway ? "all" : var.availability_zones[count.index]
    }
  )
}

# Private Routes to NAT Gateways
resource "aws_route" "private_nat" {
  count = var.single_nat_gateway ? 1 : length(var.availability_zones)

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = var.single_nat_gateway ? var.nat_gateway_ids[0] : var.nat_gateway_ids[count.index]
}

# Optional: VPC Endpoints Routes
resource "aws_route" "private_s3_endpoint" {
  count = var.s3_endpoint_id != "" ? (var.single_nat_gateway ? 1 : length(var.availability_zones)) : 0

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = var.s3_cidr_blocks[0] # AWS S3 CIDR
  vpc_endpoint_id        = var.s3_endpoint_id
}

resource "aws_route" "private_dynamodb_endpoint" {
  count = var.dynamodb_endpoint_id != "" ? (var.single_nat_gateway ? 1 : length(var.availability_zones)) : 0

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = var.dynamodb_cidr_blocks[0] # AWS DynamoDB CIDR
  vpc_endpoint_id        = var.dynamodb_endpoint_id
}

# Private App Subnet Route Table Associations
resource "aws_route_table_association" "private_app" {
  count = length(var.private_app_subnet_ids)

  subnet_id      = var.private_app_subnet_ids[count.index]
  route_table_id = var.single_nat_gateway ? aws_route_table.private[0].id : aws_route_table.private[count.index].id
}

# Private Database Subnet Route Table Associations
resource "aws_route_table_association" "private_db" {
  count = length(var.private_db_subnet_ids)

  subnet_id      = var.private_db_subnet_ids[count.index]
  route_table_id = var.single_nat_gateway ? aws_route_table.private[0].id : aws_route_table.private[count.index].id
}

# Private Cache Subnet Route Table Associations
resource "aws_route_table_association" "private_cache" {
  count = length(var.private_cache_subnet_ids)

  subnet_id      = var.private_cache_subnet_ids[count.index]
  route_table_id = var.single_nat_gateway ? aws_route_table.private[0].id : aws_route_table.private[count.index].id
}

# Optional: Isolated Route Tables for Database/Cache (no internet access)
resource "aws_route_table" "isolated" {
  count = var.create_isolated_route_tables ? (var.single_nat_gateway ? 1 : length(var.availability_zones)) : 0

  vpc_id = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = var.single_nat_gateway ? "${var.project_name}-${var.environment}-isolated-rt" : "${var.project_name}-${var.environment}-isolated-rt-${var.availability_zones[count.index]}"
      Tier = "isolated"
      AZ   = var.single_nat_gateway ? "all" : var.availability_zones[count.index]
    }
  )
}

# Isolated Route Table Associations (if enabled)
resource "aws_route_table_association" "isolated_db" {
  count = var.create_isolated_route_tables ? length(var.private_db_subnet_ids) : 0

  subnet_id      = var.private_db_subnet_ids[count.index]
  route_table_id = var.single_nat_gateway ? aws_route_table.isolated[0].id : aws_route_table.isolated[count.index].id
}

resource "aws_route_table_association" "isolated_cache" {
  count = var.create_isolated_route_tables ? length(var.private_cache_subnet_ids) : 0

  subnet_id      = var.private_cache_subnet_ids[count.index]
  route_table_id = var.single_nat_gateway ? aws_route_table.isolated[0].id : aws_route_table.isolated[count.index].id
}