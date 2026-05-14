# Architecture Deep Dive

This document provides a comprehensive technical overview of the Terraform AWS Foundation architecture.

## Table of Contents

- [Design Philosophy](#design-philosophy)
- [Layered Architecture](#layered-architecture)
- [Network Architecture](#network-architecture)
- [Security Architecture](#security-architecture)
- [High Availability](#high-availability)
- [Scalability Patterns](#scalability-patterns)
- [State Management](#state-management)
- [Service Communication](#service-communication)

---

## Design Philosophy

### Core Principles

1. **Separation of Concerns**
   - Each layer has a single, well-defined responsibility
   - Changes in one layer minimize impact on others
   - Clear ownership boundaries for teams

2. **Defense in Depth**
   - Multiple layers of security controls
   - Network segmentation with NACLs and security groups
   - Encryption at rest and in transit
   - Least privilege access

3. **Infrastructure as Code**
   - All infrastructure defined in version-controlled code
   - Reproducible deployments across environments
   - Documented through code and comments
   - Testable and validated before deployment

4. **Cloud-Native Patterns**
   - Leverage managed AWS services
   - Auto-scaling and self-healing
   - Immutable infrastructure
   - Observable and monitorable

5. **Cost Optimization**
   - Right-sized resources
   - Shared infrastructure where appropriate
   - Lifecycle policies for data
   - Tagging for cost allocation

---

## Layered Architecture

### Why Three Layers?

The infrastructure is split into three distinct layers to achieve:

- **Blast Radius Isolation**: Changes to applications don't risk networking
- **Independent Lifecycles**: Core network changes rarely, apps deploy frequently
- **Team Ownership**: Clear boundaries for Network, Platform, and App teams
- **Faster Deployments**: Smaller state files mean faster plan/apply cycles

### Layer 1: Core Network

**Purpose**: Foundation networking infrastructure

**Lifecycle**: Changes rarely (quarterly or less)

**Components**:
- VPC with custom CIDR
- Multi-tier subnet design (4 tiers)
- NAT Gateways for outbound internet access
- Internet Gateway for public subnets
- Route tables and routing
- Network ACLs
- Base security groups
- VPC Flow Logs
- Route53 private hosted zone
- VPN endpoint (optional)
- VPC peering connections (optional)

**State File**: `s3://bucket/core-network/terraform.tfstate`

**Deployment Frequency**: Rare, only for major network changes

### Layer 2: Shared Services

**Purpose**: Platform capabilities shared by multiple applications

**Lifecycle**: Changes occasionally (monthly)

**Components**:
- ECS Cluster (shared compute platform)
- ECR Registry (container images)
- Monitoring Stack (CloudWatch, dashboards, budgets)
- Security Services (centralized policies)
- S3 Infrastructure (shared buckets)

**State File**: `s3://bucket/shared-services/terraform.tfstate`

**Deployment Frequency**: Occasional, for platform updates

### Layer 3: Applications

**Purpose**: Application-specific resources

**Lifecycle**: Changes frequently (daily/weekly)

**Components**:
- ECS Services and Task Definitions
- Application Load Balancers
- RDS Databases
- ElastiCache clusters
- S3 buckets (app-specific)
- SQS queues
- SNS topics
- CloudWatch alarms
- Auto-scaling policies

**State File**: `s3://bucket/applications/{app-name}/terraform.tfstate`

**Deployment Frequency**: Frequent, per application release

---

## Network Architecture

### VPC Design

```
VPC: 10.0.0.0/16 (65,536 IPs)
├── Availability Zone A (10.0.0.0/18)
│   ├── Public Subnet:    10.0.0.0/22   (1,024 IPs)
│   ├── App Subnet:       10.0.4.0/22   (1,024 IPs)
│   ├── Database Subnet:  10.0.8.0/22   (1,024 IPs)
│   └── Cache Subnet:     10.0.12.0/22  (1,024 IPs)
│
├── Availability Zone B (10.0.64.0/18)
│   ├── Public Subnet:    10.0.64.0/22  (1,024 IPs)
│   ├── App Subnet:       10.0.68.0/22  (1,024 IPs)
│   ├── Database Subnet:  10.0.72.0/22  (1,024 IPs)
│   └── Cache Subnet:     10.0.76.0/22  (1,024 IPs)
│
└── Availability Zone C (10.0.128.0/18)
    ├── Public Subnet:    10.0.128.0/22 (1,024 IPs)
    ├── App Subnet:       10.0.132.0/22 (1,024 IPs)
    ├── Database Subnet:  10.0.136.0/22 (1,024 IPs)
    └── Cache Subnet:     10.0.140.0/22 (1,024 IPs)
```

### Subnet Tiers

**1. Public Subnets**
- Purpose: Internet-facing resources
- Resources: ALB, NAT Gateways, Bastion hosts (if needed)
- Internet: Bidirectional via Internet Gateway
- Route: 0.0.0.0/0 → Internet Gateway

**2. App Subnets (Private)**
- Purpose: Application workloads (ECS tasks, EC2 instances)
- Resources: ECS tasks, application servers
- Internet: Outbound only via NAT Gateway
- Route: 0.0.0.0/0 → NAT Gateway

**3. Database Subnets (Private)**
- Purpose: Data persistence layer
- Resources: RDS instances, Aurora clusters
- Internet: No direct internet access
- Route: Only VPC internal routes

**4. Cache Subnets (Private)**
- Purpose: In-memory caching layer
- Resources: ElastiCache (Redis, Memcached)
- Internet: No direct internet access
- Route: Only VPC internal routes

### Routing Architecture

```
┌─────────────────┐
│ Internet Gateway│
└────────┬────────┘
         │
    ┌────▼─────┐
    │  Public  │
    │ Subnets  │
    └────┬─────┘
         │
    ┌────▼─────┐
    │   NAT    │
    │ Gateways │
    └────┬─────┘
         │
    ┌────▼─────┐
    │   App    │
    │ Subnets  │
    └────┬─────┘
         │
    ┌────▼─────────┐
    │  Database &  │
    │    Cache     │
    │   Subnets    │
    └──────────────┘
```

**Why NAT Gateway per AZ?**
- High availability (no single point of failure)
- Reduced cross-AZ data transfer costs
- Better performance (lower latency)

---

## Security Architecture

### Defense in Depth

Security is implemented at multiple layers:

```
Layer 7: Application (WAF, App logic)
Layer 6: IAM (Roles, Policies)
Layer 5: Secrets Management (Secrets Manager)
Layer 4: Security Groups (Stateful firewall)
Layer 3: Network ACLs (Stateless firewall)
Layer 2: Network Segmentation (Subnets)
Layer 1: VPC Isolation (Network boundary)
```

### Security Groups

**Principle**: Start with deny-all, add specific allows

**Example: Web Application**

```hcl
# ALB Security Group
- Ingress: 443 from 0.0.0.0/0 (HTTPS from internet)
- Ingress: 80 from 0.0.0.0/0 (HTTP redirect)
- Egress: 3000 to ECS Security Group (to app)

# ECS Security Group
- Ingress: 3000 from ALB Security Group (from ALB only)
- Egress: 5432 to RDS Security Group (to database)
- Egress: 6379 to Redis Security Group (to cache)
- Egress: 443 to 0.0.0.0/0 (for API calls)

# RDS Security Group
- Ingress: 5432 from ECS Security Group (from app only)
- Egress: None (no outbound needed)

# Redis Security Group
- Ingress: 6379 from ECS Security Group (from app only)
- Egress: None (no outbound needed)
```

### IAM Roles

**Principle**: Least privilege access

**ECS Task Execution Role**:
- Pull images from ECR
- Write logs to CloudWatch
- Pull secrets from Secrets Manager

**ECS Task Role**:
- Application-specific permissions
- S3 bucket access (if needed)
- SQS/SNS permissions (if needed)
- DynamoDB access (if needed)

### Encryption

**At Rest**:
- RDS: Encrypted with AWS KMS
- ElastiCache: Encrypted with AES-256
- S3: Server-side encryption (SSE-S3 or SSE-KMS)
- EBS: Encrypted by default
- Secrets Manager: Encrypted with KMS

**In Transit**:
- ALB: HTTPS with TLS 1.2+
- RDS: SSL/TLS connections enforced
- ElastiCache: TLS encryption in transit
- VPN: IPsec encryption

---

## High Availability

### Multi-AZ Design

All critical components are deployed across 3 Availability Zones:

**Application Tier**:
- ECS tasks distributed across AZs
- ALB routes traffic to healthy targets
- Auto-scaling replaces failed tasks

**Database Tier**:
- RDS Multi-AZ for automatic failover
- Read replicas for read scaling
- Automated backups with point-in-time recovery

**Cache Tier**:
- ElastiCache cluster mode with multiple nodes
- Automatic failover to replica nodes
- Backup and restore capabilities

**Network Tier**:
- NAT Gateway in each AZ (no single point of failure)
- Multiple route tables for isolation
- VPN with redundant connections (if enabled)

### Failure Scenarios

**AZ Failure**:
- ALB stops routing to failed AZ
- ECS schedules new tasks in healthy AZs
- RDS fails over to standby (Multi-AZ)
- Redis promotes replica to primary

**Instance Failure**:
- ECS detects unhealthy task
- Starts replacement task automatically
- ALB health checks route around failed instance

**Database Failure**:
- RDS Multi-AZ automatic failover (~1-2 minutes)
- Connection string remains the same
- Application reconnects automatically

---

## Scalability Patterns

### Horizontal Scaling

**ECS Auto Scaling**:
- Target Tracking: CPU or Memory percentage
- Step Scaling: Graduated response to load
- Scheduled Scaling: Predictable traffic patterns

```hcl
# Example: Scale on CPU
- Target: 70% CPU utilization
- Scale out: Add 1 task when CPU > 70% for 3 minutes
- Scale in: Remove 1 task when CPU < 50% for 5 minutes
- Min capacity: 2 tasks
- Max capacity: 10 tasks
```

**RDS Scaling**:
- Read Replicas: Scale read traffic
- Storage Auto-scaling: Automatic storage growth
- Vertical scaling: Change instance class (requires downtime)

### Vertical Scaling

Adjustable via variables:
- ECS task CPU and memory
- RDS instance class
- ElastiCache node type

---

## State Management

### Remote State Backend

```hcl
terraform {
  backend "s3" {
    bucket         = "your-terraform-state"
    key            = "layer/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

**Why S3 + DynamoDB?**
- S3: Durable storage with versioning
- DynamoDB: Distributed locking (prevents concurrent applies)
- Encryption: State may contain sensitive data

### State File Organization

```
s3://terraform-state/
├── core-network/
│   └── terraform.tfstate
├── shared-services/
│   └── terraform.tfstate
└── applications/
    ├── app1/terraform.tfstate
    ├── app2/terraform.tfstate
    └── app3/terraform.tfstate
```

### Cross-Layer References

Layers read outputs from previous layers via remote state:

```hcl
data "terraform_remote_state" "core_network" {
  backend = "s3"
  config = {
    bucket = "terraform-state"
    key    = "core-network/terraform.tfstate"
    region = "us-east-1"
  }
}

# Use outputs
vpc_id     = data.terraform_remote_state.core_network.outputs.vpc_id
subnet_ids = data.terraform_remote_state.core_network.outputs.app_subnet_ids
```

---

## Service Communication

### Service Discovery

**AWS Cloud Map** (optional):
- DNS-based service discovery
- Automatic registration/deregistration
- Health checking
- Namespace: `internal.example.com`

**Example**:
```
http://webapp.internal.example.com:3000
http://api.internal.example.com:8080
```

### Load Balancing

**Application Load Balancer**:
- Layer 7 (HTTP/HTTPS)
- Path-based routing
- Host-based routing
- WebSocket support
- Sticky sessions

**Network Load Balancer** (optional):
- Layer 4 (TCP/UDP)
- Ultra-low latency
- Static IP addresses
- TLS termination

### Internal Communication

Services communicate via:
1. **Private DNS**: Route53 private hosted zone
2. **Security Groups**: Allow traffic between tiers
3. **VPC Endpoints**: Access AWS services privately (S3, DynamoDB, etc.)

---

## Design Decisions

Key architectural decisions and rationale:

| Decision | Rationale |
|----------|-----------|
| 3 Availability Zones | Balance between cost and HA |
| /16 VPC CIDR | Room for growth (65k IPs) |
| 4 Subnet Tiers | Clear separation of concerns |
| NAT Gateway per AZ | HA and reduced data transfer costs |
| ECS over EC2/Kubernetes | Simpler operations, lower overhead |
| RDS over self-managed | Managed backups, patching, HA |
| S3 remote state | Durability, team collaboration |
| Layered architecture | Blast radius control, faster deploys |

---

## Future Enhancements

Planned improvements:

- [ ] Multi-region support
- [ ] Transit Gateway for hub-and-spoke networking
- [ ] Service Mesh (AWS App Mesh)
- [ ] Kubernetes/EKS alternative
- [ ] GitOps with FluxCD or ArgoCD
- [ ] Infrastructure testing with Terratest
- [ ] Cost optimization recommendations
- [ ] Automated compliance scanning

---

**Questions or suggestions?** Open an issue or discussion on GitHub!
