output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "IDs of the private route tables"
  value       = aws_route_table.private[*].id
}

output "isolated_route_table_ids" {
  description = "IDs of the isolated route tables (if created)"
  value       = var.create_isolated_route_tables ? aws_route_table.isolated[*].id : []
}

output "route_table_ids" {
  description = "Map of all route table IDs"
  value = {
    public   = aws_route_table.public.id
    private  = aws_route_table.private[*].id
    isolated = var.create_isolated_route_tables ? aws_route_table.isolated[*].id : []
  }
}

output "public_route_table_associations" {
  description = "IDs of public subnet route table associations"
  value       = aws_route_table_association.public[*].id
}

output "private_route_table_associations" {
  description = "Map of private subnet route table associations"
  value = {
    app   = aws_route_table_association.private_app[*].id
    db    = aws_route_table_association.private_db[*].id
    cache = aws_route_table_association.private_cache[*].id
  }
}