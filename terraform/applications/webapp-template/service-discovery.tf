# Service Discovery for WebApp Application
# Enables direct container-to-container communication without ALB

# Service Discovery Service for WebApp
resource "aws_service_discovery_service" "webapp" {
  count = local.service_discovery_namespace_id != null ? 1 : 0

  name = "webapp"  # Will create DNS: webapp.staging.example.local

  dns_config {
    namespace_id = local.service_discovery_namespace_id

    dns_records {
      ttl  = 10
      type = "A"
    }

    routing_policy = "MULTIVALUE"
  }

  health_check_custom_config {
    failure_threshold = 1
  }

  description = "Service discovery for ${var.environment} WebApp application"

  tags = merge(local.common_tags, {
    Name = "${local.name_base}-service-discovery"
  })
}
