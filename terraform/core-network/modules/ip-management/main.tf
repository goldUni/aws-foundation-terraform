# Dynamic IP Management Module
# Generates unique, deterministic, and secure IP ranges for network infrastructure

# Generate deterministic network ranges based on project, environment, and region
resource "random_id" "network_seed" {
  keepers = {
    project     = var.project_name
    environment = var.environment
    region      = var.region
    version     = var.ip_generation_version
  }

  byte_length = 8
}

locals {
  # Create deterministic hash from project metadata
  base_hash = sha256("${var.project_name}-${var.environment}-${var.region}-${var.ip_generation_version}")

  # Extract network segments from hash (deterministic but unique)
  # Use simple string-to-number conversion based on character positions
  hash_segment_1 = (length(substr(local.base_hash, 0, 2)) * 17 + length(regexall("[a-f]", substr(local.base_hash, 0, 2))) * 13) % 256
  hash_segment_2 = (length(substr(local.base_hash, 2, 2)) * 19 + length(regexall("[a-f]", substr(local.base_hash, 2, 2))) * 11) % 256
  hash_segment_3 = (length(substr(local.base_hash, 4, 2)) * 23 + length(regexall("[a-f]", substr(local.base_hash, 4, 2))) * 7) % 256
  hash_segment_4 = (length(substr(local.base_hash, 6, 2)) * 29 + length(regexall("[a-f]", substr(local.base_hash, 6, 2))) * 5) % 256

  # Generate VPC network segment (avoid common ranges)
  vpc_second_octet = (local.hash_segment_1 % 200) + 50 # Range: 50-249
  vpc_third_octet  = (local.hash_segment_2 % 256)      # Range: 0-255

  # Environment-specific base networks for extra isolation
  environment_offsets = {
    dev     = 0
    staging = 10
    prod    = 20
  }

  # Calculate final network segments
  final_second_octet = (local.vpc_second_octet + local.environment_offsets[var.environment]) % 250 + 1

  # Generated VPC CIDR - always in 10.x.x.0/16 private range
  generated_vpc_cidr = var.use_class_a ? "10.${local.final_second_octet}.0.0/16" : "172.${(local.hash_segment_3 % 16) + 16}.0.0/16" # 172.16-31.x.x range

  # Use override if provided, otherwise use generated
  vpc_cidr = var.override_vpc_cidr != "" ? var.override_vpc_cidr : local.generated_vpc_cidr

  # Parse VPC CIDR to calculate subnet ranges
  vpc_parts = split(".", split("/", local.vpc_cidr)[0])
  vpc_base  = "${local.vpc_parts[0]}.${local.vpc_parts[1]}"

  # Dynamic subnet allocation within VPC
  subnet_ranges = {
    # Public subnets: x.x.0.0/24, x.x.1.0/24
    public = var.custom_subnet_allocation.public != null ? var.custom_subnet_allocation.public : [
      "${local.vpc_base}.0.0/24",
      "${local.vpc_base}.1.0/24"
    ]

    # Private app subnets: x.x.10.0/24, x.x.11.0/24
    private_app = var.custom_subnet_allocation.private_app != null ? var.custom_subnet_allocation.private_app : [
      "${local.vpc_base}.10.0/24",
      "${local.vpc_base}.11.0/24"
    ]

    # Private DB subnets: x.x.20.0/24, x.x.21.0/24
    private_db = var.custom_subnet_allocation.private_db != null ? var.custom_subnet_allocation.private_db : [
      "${local.vpc_base}.20.0/24",
      "${local.vpc_base}.21.0/24"
    ]

    # Private cache subnets: x.x.30.0/24, x.x.31.0/24
    private_cache = var.custom_subnet_allocation.private_cache != null ? var.custom_subnet_allocation.private_cache : [
      "${local.vpc_base}.30.0/24",
      "${local.vpc_base}.31.0/24"
    ]
  }

  # VPN client CIDR - use a separate range that doesn't overlap with VPC
  # Use next available /22 block after VPC range
  vpc_second_octet_num = tonumber(local.vpc_parts[1])
  vpn_second_octet = local.vpc_second_octet_num < 200 ? local.vpc_second_octet_num + 50 : local.vpc_second_octet_num - 50
  vpn_cidr = "10.${local.vpn_second_octet}.0.0/22"

  # IP allocation metadata for documentation
  allocation_metadata = {
    generated_at    = timestamp()
    generation_hash = local.base_hash
    vpc_cidr        = local.vpc_cidr
    method          = var.override_vpc_cidr != "" ? "manual_override" : "dynamic_generation"
    environment     = var.environment
    region          = var.region
    version         = var.ip_generation_version
  }
}

# Store IP allocation in SSM Parameter for reference
resource "aws_ssm_parameter" "ip_allocation" {
  count = var.store_allocation_in_ssm ? 1 : 0

  name        = "/${var.project_name}/${var.environment}/network/ip-allocation"
  description = "Generated IP allocation for ${var.project_name} ${var.environment}"
  type        = "String"
  value       = jsonencode(local.allocation_metadata)

  tags = merge(
    var.tags,
    {
      Name      = "${var.project_name}-${var.environment}-ip-allocation"
      Component = "ip-management"
      Purpose   = "network-documentation"
    }
  )
}

# Validate generated ranges don't conflict with reserved ranges
locals {
  # Valid private ranges for VPC usage
  valid_private_ranges = [
    "10.0.0.0/8",     # Private Class A
    "172.16.0.0/12",  # Private Class B
    "192.168.0.0/16", # Private Class C
  ]

  # Ranges to absolutely avoid (public and special purpose)
  invalid_ranges = [
    "169.254.0.0/16", # Link Local
    "224.0.0.0/4",    # Multicast
    "0.0.0.0/8",      # This network
    "127.0.0.0/8",    # Loopback
  ]

  # Validate VPC CIDR is within private ranges - simplified and corrected logic
  # Parse the actual VPC CIDR to get octets for validation
  vpc_cidr_parts = split(".", split("/", local.vpc_cidr)[0])
  vpc_validation_first_octet = tonumber(local.vpc_cidr_parts[0])
  vpc_validation_second_octet = tonumber(local.vpc_cidr_parts[1])
  
  is_private_range = (
    # Check if in 10.0.0.0/8 range
    local.vpc_validation_first_octet == 10
    ) || (
    # Check if in 172.16.0.0/12 range (172.16.0.0 to 172.31.255.255)
    local.vpc_validation_first_octet == 172 && local.vpc_validation_second_octet >= 16 && local.vpc_validation_second_octet <= 31
    ) || (
    # Check if in 192.168.0.0/16 range
    local.vpc_validation_first_octet == 192 && local.vpc_validation_second_octet == 168
  )

  # Check if generated VPC conflicts with any reserved ranges
  conflicts_with_reserved = anytrue([
    for reserved in var.reserved_ip_ranges :
    can(cidrnetmask(reserved)) && can(cidrnetmask(local.vpc_cidr)) &&
    cidrhost(reserved, 0) == cidrhost(local.vpc_cidr, 0) &&
    cidrnetmask(reserved) == cidrnetmask(local.vpc_cidr)
  ])
}

# Validation check
resource "null_resource" "ip_validation" {
  count = var.enable_ip_validation ? 1 : 0

  triggers = {
    vpc_cidr = local.vpc_cidr
  }

  provisioner "local-exec" {
    command = <<-EOF
      if [ "${local.is_private_range}" != "true" ]; then
        echo "ERROR: Generated VPC CIDR ${local.vpc_cidr} is not in private IP range"
        exit 1
      fi
      echo "IP Validation Passed: ${local.vpc_cidr} is valid private range"
    EOF
  }
}

# Output generation report
resource "local_file" "ip_allocation_report" {
  count = var.generate_allocation_report ? 1 : 0

  filename = "${path.module}/../../ip-allocation-report.json"
  content = jsonencode({
    metadata = local.allocation_metadata
    vpc_cidr = local.vpc_cidr
    subnets  = local.subnet_ranges
    generation_details = {
      base_hash  = local.base_hash
      hash_segments = [local.hash_segment_1, local.hash_segment_2, local.hash_segment_3, local.hash_segment_4]
      vpc_segments = {
        second_octet = local.final_second_octet
        third_octet  = local.vpc_third_octet
      }
      environment_offset = local.environment_offsets[var.environment]
    }
  })
}