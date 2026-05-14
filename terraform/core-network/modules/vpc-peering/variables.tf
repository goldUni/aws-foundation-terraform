variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (should be 'dev' for VPN host)"
  type        = string
}

variable "vpc_id" {
  description = "ID of the requester VPC (dev VPC)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the requester VPC (dev VPC)"
  type        = string
}

variable "private_route_table_ids" {
  description = "List of private route table IDs in the requester VPC"
  type        = list(string)
}

variable "public_route_table_ids" {
  description = "List of public route table IDs in the requester VPC (for VPN endpoint)"
  type        = list(string)
  default     = []
}

variable "peer_vpcs" {
  description = "List of VPCs to peer with"
  type = list(object({
    vpc_id                  = string
    vpc_cidr                = string
    environment             = string
    private_route_table_ids = list(string)
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
