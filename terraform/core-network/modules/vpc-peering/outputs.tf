output "peering_connection_ids" {
  description = "Map of environment names to VPC peering connection IDs"
  value = {
    for env, conn in aws_vpc_peering_connection.peer :
    env => conn.id
  }
}

output "peering_connection_status" {
  description = "Map of environment names to VPC peering connection status"
  value = {
    for env, conn in aws_vpc_peering_connection.peer :
    env => conn.accept_status
  }
}
