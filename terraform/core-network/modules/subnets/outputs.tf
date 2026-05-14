output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "IDs of private app subnets"
  value       = aws_subnet.private_app[*].id
}

output "private_db_subnet_ids" {
  description = "IDs of private database subnets"
  value       = aws_subnet.private_db[*].id
}

output "private_cache_subnet_ids" {
  description = "IDs of private cache subnets"
  value       = aws_subnet.private_cache[*].id
}

output "public_subnet_cidrs" {
  description = "CIDR blocks of public subnets"
  value       = aws_subnet.public[*].cidr_block
}

output "private_app_subnet_cidrs" {
  description = "CIDR blocks of private app subnets"
  value       = aws_subnet.private_app[*].cidr_block
}

output "private_db_subnet_cidrs" {
  description = "CIDR blocks of private database subnets"
  value       = aws_subnet.private_db[*].cidr_block
}

output "private_cache_subnet_cidrs" {
  description = "CIDR blocks of private cache subnets"
  value       = aws_subnet.private_cache[*].cidr_block
}

output "db_subnet_group_name" {
  description = "Name of the database subnet group"
  value       = aws_db_subnet_group.main.name
}

output "db_subnet_group_id" {
  description = "ID of the database subnet group"
  value       = aws_db_subnet_group.main.id
}

output "elasticache_subnet_group_name" {
  description = "Name of the ElastiCache subnet group"
  value       = local.cache_subnet_group_exists ? data.aws_elasticache_subnet_group.existing[0].name : aws_elasticache_subnet_group.main[0].name
}

output "subnet_availability_zones" {
  description = "Map of subnet types to their availability zones"
  value = {
    public        = aws_subnet.public[*].availability_zone
    private_app   = aws_subnet.private_app[*].availability_zone
    private_db    = aws_subnet.private_db[*].availability_zone
    private_cache = aws_subnet.private_cache[*].availability_zone
  }
}