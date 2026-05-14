variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "ip_generation_version" {
  description = "Version of IP generation algorithm (change to regenerate IPs)"
  type        = string
  default     = "v1.0"
}

variable "override_vpc_cidr" {
  description = "Override generated VPC CIDR with custom value (leave empty for dynamic generation)"
  type        = string
  default     = ""
  validation {
    condition     = var.override_vpc_cidr == "" || can(cidrhost(var.override_vpc_cidr, 0))
    error_message = "Override VPC CIDR must be a valid CIDR block or empty string."
  }
}

variable "use_class_a" {
  description = "Use Class A private range (10.x.x.x) instead of Class B (172.x.x.x)"
  type        = bool
  default     = true
}

variable "custom_subnet_allocation" {
  description = "Custom subnet CIDR blocks (overrides dynamic generation)"
  type = object({
    public        = optional(list(string))
    private_app   = optional(list(string))
    private_db    = optional(list(string))
    private_cache = optional(list(string))
  })
  default = {}

  # Note: Validation removed due to Terraform's eager evaluation of null values
  # Runtime validation occurs in the main.tf where these values are actually used
}

variable "enable_ip_validation" {
  description = "Enable validation of generated IP ranges"
  type        = bool
  default     = true
}

variable "store_allocation_in_ssm" {
  description = "Store IP allocation metadata in AWS Systems Manager Parameter Store"
  type        = bool
  default     = true
}

variable "generate_allocation_report" {
  description = "Generate local IP allocation report file"
  type        = bool
  default     = false
}

# ============================================================
# SECURITY NOTE: These are well-known public IP ranges that
# we want to AVOID when generating dynamic networks. These
# are NOT Example's actual network ranges - those are
# dynamically generated and never stored in code.
# ============================================================
variable "reserved_ip_ranges" {
  description = "Well-known IP ranges to avoid for conflict prevention - these are public knowledge ranges"
  type        = list(string)
  default = [
    # Corporate common ranges
    "10.0.0.0/16",   # Very common corporate network
    "10.1.0.0/16",   # Very common corporate network
    "10.10.0.0/16",  # Common corporate network
    "10.100.0.0/16", # Common corporate network
    "10.2.0.0/16",   # Corporate network
    "10.3.0.0/16",   # Corporate network

    # Cloud provider defaults
    "172.31.0.0/16", # AWS default VPC (all regions)
    "10.240.0.0/16", # Google Cloud default
    "10.0.0.0/8",    # Azure default range (being extra careful)

    # Container orchestration defaults
    "172.17.0.0/16", # Docker default bridge network
    "172.18.0.0/16", # Docker custom bridge networks
    "172.19.0.0/16", # Docker custom bridge networks
    "172.20.0.0/14", # Docker Swarm overlay networks
    "10.244.0.0/16", # Kubernetes pod network (Flannel)
    "10.96.0.0/12",  # Kubernetes service network
    "10.254.0.0/16", # Kubernetes often used

    # Home/Small office routers (entire ranges for safety)
    "192.168.0.0/16", # Entire home router range (covers all)
    "172.16.0.0/12",  # Private range often used in small offices

    # VPN common ranges
    "10.8.0.0/16",   # OpenVPN default
    "10.255.0.0/16", # Corporate VPN common
    "10.11.0.0/16",  # WireGuard common
    "10.13.37.0/24", # Tailscale default

    # Virtualization platforms
    "192.168.122.0/24", # KVM/libvirt default
    "172.16.0.0/16",    # VMware default
    "10.0.2.0/24",      # VirtualBox NAT
    "10.0.3.0/24",      # VirtualBox Host-Only

    # Development environments
    "10.20.0.0/16",  # Common dev environment
    "10.30.0.0/16",  # Common test environment
    "10.200.0.0/16", # Local development

    # Mesh networks and overlays
    "100.64.0.0/10", # CGNAT range (avoid for private use)
    "10.42.0.0/16",  # Rancher/K3s default
    "10.43.0.0/16",  # Rancher/K3s services
  ]

  validation {
    condition     = length(var.reserved_ip_ranges) > 0
    error_message = "At least one reserved IP range must be specified for conflict prevention."
  }
}

variable "ip_conflict_detection" {
  description = "Enable detection of IP conflicts with reserved ranges"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}