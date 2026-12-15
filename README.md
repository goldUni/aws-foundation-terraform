# Terraform AWS Foundation

> **Enterprise-grade AWS infrastructure foundation using layered architecture principles**

[![Terraform](https://img.shields.io/badge/Terraform-1.0%2B-623CE4?logo=terraform)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?logo=amazon-aws)](https://aws.amazon.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A production-ready, modular Terraform infrastructure template for AWS that implements a **layered architecture** approach, separating concerns between networking, shared services, and applications. Perfect for startups scaling to production or teams looking to learn AWS best practices.

---

## What is this project?

This project provides a **complete AWS infrastructure foundation** that you can use as a starting point for your own production environments. It's based on real-world production experience and implements industry best practices for:

- **Scalability** - Grow from startup to enterprise
- **Security** - Defense in depth, least privilege, encryption
- **Maintainability** - Modular design, clear separation of concerns
- **Cost Optimization** - Shared resources, right-sizing, tagging
- **Reliability** - Multi-AZ, auto-scaling, monitoring

---

## Architecture Overview

The infrastructure is organized into **three distinct layers**, each with its own lifecycle and responsibilities:

```
┌─────────────────────────────────────────┐
│         APPLICATIONS LAYER              │
│  (ECS Services, Databases, Queues)      │
│  • Independent deployment               │
│  • Application-specific resources       │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│       SHARED SERVICES LAYER             │
│  (ECS Cluster, ECR, Monitoring)         │
│  • Platform services                    │
│  • Shared by multiple apps              │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│         CORE NETWORK LAYER              │
│  (VPC, Subnets, NAT, Security Groups)   │
│  • Foundation infrastructure            │
│  • Rarely changes                       │
└─────────────────────────────────────────┘
```

### Why Layered Architecture?

**Traditional Monolithic Approach:**
- Single state file = blast radius affects everything
- Changes to networking can break applications
- Difficult to assign team ownership
- Long apply times, high risk deployments

**Layered Approach (This Project):**
- Independent state per layer = isolated blast radius
- Core network changes are rare and controlled
- Clear team ownership (Network, Platform, App teams)
- Fast deployments, low risk changes

---

## Key Features

### Core Network Layer
- **Multi-tier VPC** with public, private app, database, and cache subnets
- **High Availability** - Multi-AZ deployment across 3 availability zones
- **IPv4 and IPv6 support** for future-proofing
- **VPN Access** - Client VPN for secure administrative access
- **VPC Peering** - Connect multiple VPCs securely
- **Network ACLs** - Additional security layer beyond security groups
- **VPC Flow Logs** - Network monitoring and troubleshooting
- **Route53 Private Hosted Zone** - Internal DNS resolution

### Shared Services Layer
- **ECS Cluster** - Shared container orchestration platform
- **ECR Registry** - Private Docker image storage
- **Monitoring Stack** - CloudWatch dashboards, alarms, budgets
- **Security Services** - Centralized security configurations
- **S3 Infrastructure** - Shared storage buckets with lifecycle policies

### Application Layer (Templates)
- **ECS Service** - Containerized application deployment
- **Application Load Balancer** - Layer 7 load balancing with SSL/TLS
- **RDS Database** - Managed PostgreSQL/MySQL with backups
- **ElastiCache Redis** - In-memory caching and sessions
- **Auto Scaling** - CPU/Memory based scaling policies
- **Service Discovery** - AWS Cloud Map integration
- **Blue/Green Deployments** - Zero-downtime deployments
- **CloudWatch Monitoring** - Comprehensive metrics and alarms

### Security Features
- **Least Privilege IAM** - Task-specific roles with minimal permissions
- **Secrets Management** - AWS Secrets Manager integration
- **Encryption** - At-rest and in-transit encryption
- **Security Groups** - Fine-grained network access control
- **Private Subnets** - Applications run in private network space
- **WAF Ready** - Web Application Firewall integration points
- **Compliance Tagging** - Cost center, ownership, backup tags

### DevOps & Automation
- **CI/CD Ready** - CircleCI and GitHub Actions examples
- **OIDC Authentication** - No long-lived credentials in CI/CD
- **Remote State** - S3 backend with DynamoDB locking
- **Multi-Environment** - Dev, Staging, Production configurations
- **Infrastructure Testing** - Validation scripts included
- **Cost Estimation** - Built-in cost tracking tags

---

## Project Structure

```
terraform-aws-foundation/
├── terraform/
│   ├── core-network/              # Layer 1: Foundation
│   │   ├── modules/               # VPC, subnets, routing, security
│   │   ├── environments/          # Dev, staging, prod configs
│   │   ├── main.tf
│   │   └── README.md
│   │
│   ├── shared-services/           # Layer 2: Platform
│   │   ├── ecs-cluster/           # Shared ECS cluster
│   │   ├── ecr-registry/          # Container registry
│   │   ├── monitoring-stack/      # CloudWatch, budgets
│   │   └── README.md
│   │
│   ├── applications/              # Layer 3: Apps
│   │   └── webapp-template/       # Example application
│   │       ├── environments/      # Per-env configurations
│   │       ├── main.tf
│   │       └── README.md
│   │
│   └── modules/                   # Reusable modules
│       └── application-security/  # Common security patterns
│
├── examples/
│   ├── simple-webapp/             # Basic web application
│   ├── microservices/             # Multi-service architecture
│   └── multi-region/              # Advanced: Multi-region setup
│
├── docs/
│   ├── GETTING-STARTED.md         # Quick start guide
│   ├── ARCHITECTURE.md            # Deep dive into design
│   ├── CONFIGURATION.md           # Configuration reference
│   ├── DEPLOYMENT.md              # Deployment strategies
│   ├── SECURITY.md                # Security best practices
│   ├── TROUBLESHOOTING.md         # Common issues & solutions
│   └── diagrams/                  # Architecture diagrams
│
├── scripts/
│   ├── setup.sh                   # Initial setup automation
│   ├── validate.sh                # Pre-deployment validation
│   └── cost-estimate.sh           # Cost calculator
│
├── .github/
│   └── workflows/                 # GitHub Actions CI/CD
│
└── README.md                      # This file
```

---

## Quick Start

### Prerequisites

- **Terraform** >= 1.0.0 ([Install](https://learn.hashicorp.com/tutorials/terraform/install-cli))
- **AWS CLI** >= 2.0.0 ([Install](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html))
- **AWS Account** with administrative access
- **S3 Bucket** for Terraform state (create before starting)

### Step 1: Deploy Core Network (Required First)

```bash
cd terraform/core-network

# Copy example configuration
cp environments/dev.tfvars.example environments/dev.tfvars

# Edit with your values
vim environments/dev.tfvars

# Initialize and deploy
terraform init
terraform plan -var-file=environments/dev.tfvars
terraform apply -var-file=environments/dev.tfvars
```

### Step 2: Deploy Shared Services (Optional but Recommended)

```bash
cd terraform/shared-services

# Initialize and deploy
terraform init
terraform apply
```

### Step 3: Deploy Your Application

```bash
cd terraform/applications/webapp-template

# Copy example configuration
cp environments/dev.tfvars.example environments/dev.tfvars

# Edit with your values
vim environments/dev.tfvars

# Deploy
terraform init
terraform plan -var-file=environments/dev.tfvars
terraform apply -var-file=environments/dev.tfvars
```

For detailed instructions, see [GETTING-STARTED.md](docs/GETTING-STARTED.md).

---

## Use Cases

This infrastructure foundation is designed for:

- **Startups** - Get production-ready infrastructure without months of setup
- **Scale-ups** - Refactor from monolithic infrastructure to layered approach
- **Enterprises** - Standardize infrastructure across teams and projects
- **Learning** - Study real-world AWS architecture patterns
- **Interviews** - Demonstrate infrastructure expertise in portfolio

---

## Learning Resources

Each layer includes:

- **Detailed README** - Explains design decisions and usage
- **Inline Comments** - Every resource is documented
- **Architecture Diagrams** - Visual representation of components
- **Decision Records** - Why we made specific choices

Check out the [docs/](docs/) directory for comprehensive guides.

---

## Contributing

Contributions are welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

Areas we'd love help with:
- Additional application templates
- Multi-region examples
- Kubernetes/EKS version
- Azure/GCP alternatives
- Improved documentation
- Bug fixes and optimizations

---

## Cost Estimation

The infrastructure costs depend on your usage, but here's a rough estimate for a **small production** environment:

| Component | Monthly Cost (Approx.) |
|-----------|----------------------|
| VPC, NAT Gateway | $32 - $45 |
| ECS Cluster (2 tasks) | $50 - $70 |
| RDS (db.t3.medium) | $70 - $100 |
| ElastiCache (cache.t3.small) | $25 - $35 |
| ALB | $20 - $25 |
| CloudWatch, S3, misc | $10 - $20 |
| **Total** | **~$207 - $295/month** |

**Cost Optimization Tips:**
- Use `t3` instances (burstable credits)
- Enable RDS auto-scaling storage
- Use S3 lifecycle policies
- Implement AWS Budgets (included)
- Review CloudWatch logs retention

---

## Security

This project implements security best practices, but **you are responsible** for:

- Regular security audits
- Keeping Terraform and providers updated
- Rotating credentials and secrets
- Reviewing IAM policies
- Monitoring CloudTrail logs
- Implementing application-level security

**Never commit** credentials, secrets, or sensitive data to version control.

See [SECURITY.md](docs/SECURITY.md) for detailed security guidance.

---

## License

This project is licensed under the **MIT License** - see [LICENSE](LICENSE) file for details.

---

## Acknowledgments

This infrastructure template is based on:

- **AWS Well-Architected Framework** - Security, reliability, performance
- **Terraform Best Practices** - Module design, state management
- **Real Production Experience** - Battle-tested patterns and solutions
- **Community Feedback** - Incorporating lessons from the field

---

## Support & Contact

- **Issues**: [GitHub Issues](https://github.com/yourusername/terraform-aws-foundation/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/terraform-aws-foundation/discussions)
- **Security**: Please report security issues privately via email

---

If you find this project helpful, please consider giving it a star. It helps others discover the project and motivates continued development.
