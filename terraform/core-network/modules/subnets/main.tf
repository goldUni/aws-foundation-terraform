resource "aws_subnet" "public" {
  count = length(var.availability_zones)

  vpc_id                  = var.vpc_id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  ipv6_cidr_block                 = var.enable_ipv6 ? cidrsubnet(var.vpc_ipv6_cidr_block, 8, count.index) : null
  assign_ipv6_address_on_creation = var.enable_ipv6

  tags = merge(
    var.tags,
    var.eks_public_subnet_tags,
    {
      Name = "${var.project_name}-${var.environment}-public-${var.availability_zones[count.index]}"
      Tier = "public"
    }
  )
}

resource "aws_subnet" "private_app" {
  count = length(var.availability_zones)

  vpc_id            = var.vpc_id
  cidr_block        = var.private_app_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  ipv6_cidr_block                 = var.enable_ipv6 ? cidrsubnet(var.vpc_ipv6_cidr_block, 8, count.index + 10) : null
  assign_ipv6_address_on_creation = var.enable_ipv6

  tags = merge(
    var.tags,
    var.eks_private_subnet_tags,
    {
      Name = "${var.project_name}-${var.environment}-private-app-${var.availability_zones[count.index]}"
      Tier = "private-app"
    }
  )
}

resource "aws_subnet" "private_db" {
  count = length(var.availability_zones)

  vpc_id            = var.vpc_id
  cidr_block        = var.private_db_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  ipv6_cidr_block                 = var.enable_ipv6 ? cidrsubnet(var.vpc_ipv6_cidr_block, 8, count.index + 20) : null
  assign_ipv6_address_on_creation = var.enable_ipv6

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-private-db-${var.availability_zones[count.index]}"
      Tier = "private-db"
    }
  )
}

resource "aws_subnet" "private_cache" {
  count = length(var.availability_zones)

  vpc_id            = var.vpc_id
  cidr_block        = var.private_cache_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  ipv6_cidr_block                 = var.enable_ipv6 ? cidrsubnet(var.vpc_ipv6_cidr_block, 8, count.index + 30) : null
  assign_ipv6_address_on_creation = var.enable_ipv6

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-private-cache-${var.availability_zones[count.index]}"
      Tier = "private-cache"
    }
  )
}

# DB Subnet Group for RDS
resource "aws_db_subnet_group" "main" {
  name       = "${lower(var.project_name)}-${var.environment}-db-subnet-group"
  subnet_ids = aws_subnet.private_db[*].id

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-db-subnet-group"
    }
  )
}

# ElastiCache Subnet Group
locals {
  cache_subnet_group_name = "${lower(var.project_name)}-${var.environment}-cache-subnet-group"
}

# Use external data source to check if ElastiCache subnet group exists
data "external" "check_elasticache_subnet_group" {
  program = ["bash", "-c", <<-EOF
    if aws elasticache describe-cache-subnet-groups --cache-subnet-group-name "${local.cache_subnet_group_name}" >/dev/null 2>&1; then
      echo '{"exists": "true"}'
    else
      echo '{"exists": "false"}'
    fi
  EOF
  ]
}

locals {
  # Check if our subnet group already exists
  cache_subnet_group_exists = data.external.check_elasticache_subnet_group.result.exists == "true"
}

# Import existing subnet group if it exists
data "aws_elasticache_subnet_group" "existing" {
  count = local.cache_subnet_group_exists ? 1 : 0
  name  = local.cache_subnet_group_name
}

# Create ElastiCache subnet group only if it doesn't exist
resource "aws_elasticache_subnet_group" "main" {
  count = local.cache_subnet_group_exists ? 0 : 1

  name       = local.cache_subnet_group_name
  subnet_ids = aws_subnet.private_cache[*].id

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-${var.environment}-cache-subnet-group"
    }
  )

  lifecycle {
    create_before_destroy = true
    
    # Precondition to ensure subnets exist before creating subnet group
    precondition {
      condition     = length(aws_subnet.private_cache) > 0
      error_message = "Private cache subnets must exist before creating ElastiCache subnet group."
    }
  }
}