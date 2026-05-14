output "public_nacl_id" {
  description = "ID of the public subnet Network ACL"
  value       = aws_network_acl.public.id
}

output "private_app_nacl_id" {
  description = "ID of the private app subnet Network ACL"
  value       = aws_network_acl.private_app.id
}

output "private_db_nacl_id" {
  description = "ID of the private database subnet Network ACL"
  value       = aws_network_acl.private_db.id
}

output "private_cache_nacl_id" {
  description = "ID of the private cache subnet Network ACL"
  value       = aws_network_acl.private_cache.id
}

output "nacl_ids" {
  description = "Map of all Network ACL IDs"
  value = {
    public        = aws_network_acl.public.id
    private_app   = aws_network_acl.private_app.id
    private_db    = aws_network_acl.private_db.id
    private_cache = aws_network_acl.private_cache.id
  }
}