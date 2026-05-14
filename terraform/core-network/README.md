# Core Network Layer

This layer provides the foundation networking infrastructure for all applications.

## Overview

The core network layer establishes:
- VPC with custom CIDR block
- Multi-tier subnet architecture (Public, App, Database, Cache)
- Internet Gateway and NAT Gateways
- Route tables and routing configuration
- Security groups (base set)
- Network ACLs
- VPC Flow Logs
- Route53 private hosted zone
- VPN endpoint (optional)
- VPC peering (optional)

## Architecture

```
VPC (10.0.0.0/16)
├── Public Subnets (3 AZs)
│   ├── Internet Gateway
│   ├── NAT Gateways
│   └── Application Load Balancers
│
├── App Subnets (3 AZs) - Private
│   ├── ECS Tasks
│   └── EC2 Instances
│
├── Database Subnets (3 AZs) - Private
│   └── RDS Instances
│
└── Cache Subnets (3 AZs) - Private
    └── ElastiCache Clusters
```

## Prerequisites

- AWS Account
- Terraform >= 1.0.0
- S3 bucket for Terraform state
- DynamoDB table for state locking

## Usage

### 1. Configure Backend

Edit `backend.tf` with your S3 bucket:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "core-network/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

### 2. Create Environment Configuration

```bash
cp environments/dev.tfvars.example environments/dev.tfvars
vim environments/dev.tfvars
```

### 3. Deploy

```bash
terraform init
terraform plan -var-file=environments/dev.tfvars
terraform apply -var-file=environments/dev.tfvars
```

## Configuration

See `environments/*.tfvars.example` for all available options.

### Key Variables

| Name | Description | Type | Required |
|------|-------------|------|----------|
| `environment` | Environment name (dev, staging, prod) | `string` | yes |
| `aws_region` | AWS region | `string` | yes |
| `vpc_cidr` | VPC CIDR block | `string` | yes |
| `availability_zones` | List of AZs to use | `list(string)` | yes |
| `enable_vpn` | Enable VPN endpoint | `bool` | no |
| `enable_vpc_flow_logs` | Enable VPC Flow Logs | `bool` | yes |

## Outputs

This layer exports outputs used by other layers:

- `vpc_id` - VPC identifier
- `vpc_cidr_block` - VPC CIDR range
- `public_subnet_ids` - Public subnet IDs
- `app_subnet_ids` - Private app subnet IDs
- `db_subnet_ids` - Database subnet IDs
- `cache_subnet_ids` - Cache subnet IDs
- `nat_gateway_ids` - NAT Gateway IDs
- `private_hosted_zone_id` - Route53 private zone ID

## Modules

This layer uses the following modules:

- `modules/vpc` - VPC creation
- `modules/subnets` - Subnet configuration
- `modules/routing` - Route tables and routing
- `modules/nat-gateway` - NAT Gateway setup
- `modules/security-groups` - Base security groups
- `modules/network-acls` - Network ACL configuration
- `modules/monitoring` - VPC Flow Logs
- `modules/vpn` (optional) - VPN endpoint

## Important Notes

**Note:****This layer must be deployed FIRST** before any other layers.

**Note:****Changes to this layer affect ALL applications**. Exercise caution when modifying.

**Note:****NAT Gateways incur costs** (~$32/month per NAT Gateway). This template creates one per AZ (3 total).

## Next Steps

After deploying the core network:

1. Deploy the [Shared Services Layer](../shared-services/)
2. Deploy your [Applications](../applications/)

## Troubleshooting

### Issue: NAT Gateway creation timeout

**Solution**: AWS can take 5-10 minutes to create NAT Gateways. Be patient.

### Issue: Insufficient EIPs

**Solution**: Request an EIP quota increase in the AWS Console.

### Issue: VPC CIDR conflicts

**Solution**: Choose a CIDR that doesn't conflict with your existing networks.

---

For more details, see the main [Architecture Documentation](../../docs/ARCHITECTURE.md).
