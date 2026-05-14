output "vpn_endpoint_id" {
  description = "ID of the Client VPN endpoint"
  value       = aws_ec2_client_vpn_endpoint.main.id
}

output "vpn_endpoint_dns_name" {
  description = "DNS name of the Client VPN endpoint"
  value       = aws_ec2_client_vpn_endpoint.main.dns_name
}

output "vpn_client_config_file" {
  description = "Path to the generated VPN client configuration file"
  value       = local_file.vpn_client_config.filename
}

output "vpn_ca_certificate" {
  description = "CA certificate for VPN (for creating additional client certificates)"
  value       = tls_self_signed_cert.ca.cert_pem
  sensitive   = true
}

output "vpn_ca_private_key" {
  description = "CA private key for VPN (for creating additional client certificates)"
  value       = tls_private_key.ca.private_key_pem
  sensitive   = true
}