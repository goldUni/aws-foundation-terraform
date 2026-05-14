# Getting Started with Terraform AWS Foundation

This guide will walk you through deploying the complete infrastructure stack from scratch.

## Table of Contents

- [Prerequisites](#prerequisites)
- [Initial Setup](#initial-setup)
- [Layer 1: Core Network](#layer-1-core-network)
- [Layer 2: Shared Services](#layer-2-shared-services)
- [Layer 3: Application](#layer-3-application)
- [Verification](#verification)
- [Next Steps](#next-steps)

---

## Prerequisites

### Required Tools

1. **Terraform** >= 1.0.0
   ```bash
   # Install via Homebrew (macOS)
   brew tap hashicorp/tap
   brew install hashicorp/tap/terraform

   # Verify installation
   terraform --version
   ```

2. **AWS CLI** >= 2.0.0
   ```bash
   # Install via Homebrew (macOS)
   brew install awscli

   # Verify installation
   aws --version
   ```

3. **Git**
   ```bash
   git --version
   ```

### AWS Account Setup

1. **AWS Account** with administrative access
2. **AWS Credentials** configured locally
   ```bash
   aws configure
   # Enter your AWS Access Key ID
   # Enter your AWS Secret Access Key
   # Default region: us-east-1 (or your preference)
   # Default output format: json
   ```

3. **Verify AWS Access**
   ```bash
   aws sts get-caller-identity
   ```

### Create Terraform State Storage

Before deploying any infrastructure, create an S3 bucket for Terraform state:

```bash
# Set your preferred region and bucket name
export AWS_REGION=us-east-1
export STATE_BUCKET=your-company-terraform-state

# Create the S3 bucket
aws s3 mb s3://${STATE_BUCKET} --region ${AWS_REGION}

# Enable versioning (important for state recovery)
aws s3api put-bucket-versioning \
  --bucket ${STATE_BUCKET} \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket ${STATE_BUCKET} \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

# Block public access
aws s3api put-public-access-block \
  --bucket ${STATE_BUCKET} \
  --public-access-block-configuration \
    BlockPublicAcls=true,\
    IgnorePublicAcls=true,\
    BlockPublicPolicy=true,\
    RestrictPublicBuckets=true

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region ${AWS_REGION}
```

---

## Initial Setup

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/terraform-aws-foundation.git
cd terraform-aws-foundation
```

### 2. Understand the Deployment Order

The layers **must** be deployed in this order:

```
1. Core Network      (foundation)
   ↓
2. Shared Services   (platform)
   ↓
3. Applications      (workloads)
```

**Why?** Each layer depends on outputs from the previous layer.

---

## Layer 1: Core Network

The core network provides the foundation VPC, subnets, routing, and security groups.

### 1. Navigate to Core Network

```bash
cd terraform/core-network
```

### 2. Configure Backend

Edit `backend.tf` to use your S3 bucket:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-company-terraform-state"  # Your bucket name
    key            = "core-network/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

### 3. Configure Environment

Copy the example configuration:

```bash
cp environments/dev.tfvars.example environments/dev.tfvars
```

Edit `environments/dev.tfvars` with your settings:

```hcl
# environments/dev.tfvars
environment = "dev"
aws_region  = "us-east-1"

# Network Configuration
vpc_cidr           = "10.0.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

# VPN Configuration (optional - set to false to skip VPN)
enable_vpn         = false
vpn_cidr_block     = "172.16.0.0/22"

# Monitoring
enable_vpc_flow_logs = true
flow_logs_retention_days = 7

# Tags
tags = {
  Project     = "MyProject"
  Environment = "Development"
  ManagedBy   = "Terraform"
}
```

### 4. Initialize and Deploy

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan -var-file=environments/dev.tfvars

# Deploy (will take 5-10 minutes)
terraform apply -var-file=environments/dev.tfvars
```

### 5. Save Outputs

The core network outputs important values needed by other layers:

```bash
# View outputs
terraform output

# Save for reference
terraform output -json > outputs.json
```

Key outputs:
- `vpc_id` - VPC identifier
- `public_subnet_ids` - Public subnet IDs
- `app_subnet_ids` - Private app subnet IDs
- `db_subnet_ids` - Database subnet IDs
- `vpc_cidr_block` - VPC CIDR range

---

## Layer 2: Shared Services

Shared services provide platform capabilities used by multiple applications.

### 1. Navigate to Shared Services

```bash
cd ../shared-services
```

### 2. Configure Backend

Edit `backend.tf`:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-company-terraform-state"
    key            = "shared-services/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

### 3. Configure Data Sources

The shared services layer reads outputs from core network. Edit `main.tf` to reference the correct state:

```hcl
data "terraform_remote_state" "core_network" {
  backend = "s3"
  config = {
    bucket = "your-company-terraform-state"
    key    = "core-network/terraform.tfstate"
    region = "us-east-1"
  }
}
```

### 4. Deploy Shared Services

```bash
# Initialize
terraform init

# Plan
terraform plan

# Apply
terraform apply
```

This deploys:
- ECS Cluster
- ECR Registry
- Monitoring Stack (CloudWatch, Budgets)
- S3 Infrastructure

---

## Layer 3: Application

Deploy your first application using the provided template.

### 1. Navigate to Application Template

```bash
cd ../applications/webapp-template
```

### 2. Configure Backend

Edit `backend.tf`:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-company-terraform-state"
    key            = "applications/webapp/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

### 3. Configure Application

Copy and edit the environment configuration:

```bash
cp environments/dev.tfvars.example environments/dev.tfvars
vim environments/dev.tfvars
```

```hcl
# environments/dev.tfvars
environment = "dev"
aws_region  = "us-east-1"

# Application Configuration
app_name    = "myapp"
app_port    = 3000

# Container Configuration
container_image     = "your-account-id.dkr.ecr.us-east-1.amazonaws.com/myapp"
container_image_tag = "latest"
cpu                 = 512
memory              = 1024
desired_count       = 2

# Database Configuration
db_instance_class   = "db.t3.micro"
db_name            = "myapp_dev"
db_username        = "myapp_admin"

# Redis Configuration
redis_node_type     = "cache.t3.micro"
redis_num_cache_nodes = 1

# Environment Variables
environment_variables = {
  NODE_ENV = "development"
  LOG_LEVEL = "info"
}

# Secrets (stored in AWS Secrets Manager)
secrets = {
  DATABASE_PASSWORD = "arn:aws:secretsmanager:us-east-1:123456789:secret:myapp/db-password"
  API_KEY          = "arn:aws:secretsmanager:us-east-1:123456789:secret:myapp/api-key"
}

# Tags
tags = {
  Application = "MyApp"
  Environment = "Development"
}
```

### 4. Create Secrets

Before deploying, create the required secrets:

```bash
# Database password
aws secretsmanager create-secret \
  --name myapp/db-password \
  --secret-string "your-secure-db-password" \
  --region us-east-1

# API key
aws secretsmanager create-secret \
  --name myapp/api-key \
  --secret-string "your-api-key" \
  --region us-east-1
```

### 5. Deploy Application

```bash
# Initialize
terraform init

# Plan
terraform plan -var-file=environments/dev.tfvars

# Apply
terraform apply -var-file=environments/dev.tfvars
```

This deploys:
- ECS Service with auto-scaling
- Application Load Balancer
- RDS PostgreSQL database
- ElastiCache Redis cluster
- CloudWatch alarms and dashboards
- Security groups and IAM roles

---

## Verification

### 1. Check Infrastructure

```bash
# List ECS services
aws ecs list-services --cluster your-cluster-name

# Check ALB
aws elbv2 describe-load-balancers

# Verify RDS
aws rds describe-db-instances

# Check ElastiCache
aws elasticache describe-cache-clusters
```

### 2. Access Your Application

Get the ALB DNS name:

```bash
cd terraform/applications/webapp-template
terraform output alb_dns_name
```

Test the endpoint:

```bash
curl http://your-alb-dns-name.us-east-1.elb.amazonaws.com
```

### 3. View Logs

```bash
# ECS task logs
aws logs tail /ecs/myapp --follow

# ALB access logs (if enabled)
aws logs tail /aws/elasticloadbalancing/myapp --follow
```

### 4. Check Monitoring

Go to AWS Console → CloudWatch → Dashboards to view:
- Application metrics
- Database performance
- Cache hit rates
- ALB requests/errors

---

## Next Steps

### Production Deployment

1. **Create Production Environment**
   ```bash
   cp environments/dev.tfvars environments/prod.tfvars
   # Edit prod.tfvars with production settings
   ```

2. **Enable Production Features**
   - Multi-AZ RDS
   - Redis cluster mode
   - Increased retention periods
   - Enhanced monitoring
   - Backup policies

3. **Set Up CI/CD**
   - See [docs/DEPLOYMENT.md](DEPLOYMENT.md)
   - GitHub Actions or CircleCI examples provided

### Security Hardening

- Enable AWS WAF on ALB
- Set up AWS GuardDuty
- Configure AWS Config rules
- Enable CloudTrail logging
- Review IAM policies

### Cost Optimization

- Right-size instances based on metrics
- Enable RDS storage auto-scaling
- Use S3 lifecycle policies
- Set up AWS Budgets alerts
- Review unused resources

### Learn More

- [ARCHITECTURE.md](ARCHITECTURE.md) - Deep dive into design
- [CONFIGURATION.md](CONFIGURATION.md) - All configuration options
- [SECURITY.md](SECURITY.md) - Security best practices
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) - Common issues

---

## Getting Help

- **Issues**: [GitHub Issues](https://github.com/yourusername/terraform-aws-foundation/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/terraform-aws-foundation/discussions)
- **Documentation**: Check the [docs/](.) directory

---

**Congratulations!** You've successfully deployed the Terraform AWS Foundation infrastructure.
