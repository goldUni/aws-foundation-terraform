locals {
  common_tags = merge(
    var.tags,
    {
      Environment = var.environment
      Project     = var.project_name
      Owner       = var.owner
      CostCenter  = var.cost_center
      Application = var.application
      ManagedBy   = "Terraform"
      CreatedAt   = timestamp()
    }
  )

  # Dynamic IP allocation from IP Management module
  # Generates secure, deterministic IP ranges that won't be exposed in Git
  subnet_cidrs = module.ip_management.subnet_cidrs

  # VPC CIDR from dynamic generation
  vpc_cidr = module.ip_management.vpc_cidr

  # EKS/ECS subnet tags
  eks_cluster_name = "${var.project_name}-${var.environment}"

  eks_subnet_tags = {
    public = {
      "kubernetes.io/role/elb"                        = "1"
      "kubernetes.io/cluster/${local.eks_cluster_name}" = "shared"
    }
    private = {
      "kubernetes.io/role/internal-elb"               = "1"
      "kubernetes.io/cluster/${local.eks_cluster_name}" = "shared"
    }
  }

  # Determine number of NAT Gateways based on environment
  nat_gateway_count = var.single_nat_gateway ? 1 : length(var.availability_zones)
}
