# Shared Services

Platform services that are shared across multiple applications to reduce costs and improve consistency.

## Overview

Shared services provide common functionality needed by multiple applications while maintaining economies of scale and operational efficiency.

## Services

### RDS Databases (`/rds-databases/`)
- **Purpose**: Shared PostgreSQL/MySQL instances
- **Benefits**: Cost optimization, centralized backups, unified monitoring
- **Usage**: Multiple applications, multiple databases per instance

### ElastiCache (`/elasticache/`)
- **Purpose**: Shared Redis/Memcached clusters
- **Benefits**: Reduced memory costs, session sharing, caching layer
- **Usage**: Session storage, application caching, pub/sub messaging

### Load Balancers (`/load-balancers/`)
- **Purpose**: Shared ALB/NLB for multiple applications
- **Benefits**: SSL termination, routing rules, cost consolidation
- **Usage**: Multi-tenant applications, microservices routing

## Architecture Benefits

### 1. **Cost Optimization**
```
Traditional (Per App):     Shared Services:
┌─────────────────┐       ┌─────────────────┐
│ App1 + RDS      │       │     App1        │
│ App2 + RDS      │  =>   │     App2        │
│ App3 + RDS      │       │     App3        │
└─────────────────┘       │   Shared RDS    │
                          └─────────────────┘
3x RDS instances          1x RDS instance
```

### 2. **Operational Efficiency**
- Single backup strategy
- Unified monitoring
- Centralized security patches
- Consistent configurations

### 3. **Resource Utilization**
- Better CPU/memory utilization
- Connection pooling
- Shared maintenance windows

## Usage Patterns

### 1. **Database Per Application**
```hcl
# Applications reference shared RDS
data "terraform_remote_state" "shared_rds" {
  backend = "s3"
  config = {
    bucket = "example-terraform-state"
    key    = "shared-services/rds-databases/terraform.tfstate"
    region = var.region
  }
}

# Use shared RDS endpoint
database_url = data.terraform_remote_state.shared_rds.outputs.database_endpoints.main
```

### 2. **Cache Per Application**
```hcl
# Reference shared ElastiCache
cache_endpoint = data.terraform_remote_state.shared_cache.outputs.redis_endpoint
```

### 3. **Shared Load Balancer**
```hcl
# Add listener rules to shared ALB
resource "aws_lb_listener_rule" "app" {
  listener_arn = data.terraform_remote_state.shared_alb.outputs.https_listener_arn

  condition {
    host_header {
      values = ["myapp.example.com"]
    }
  }
  # ...
}
```

## Service Configuration

### RDS Databases
```hcl
# Multi-database setup
databases = {
  order_service = {
    name = "orders"
    user = "order_app"
  }
  user_api = {
    name = "users"
    user = "user_app"
  }
  analytics = {
    name = "analytics"
    user = "analytics_ro"
  }
}
```

### ElastiCache
```hcl
# Multi-tenant Redis
redis_clusters = {
  sessions = {
    node_type = "cache.t3.micro"
    purpose   = "session_storage"
  }
  cache = {
    node_type = "cache.r6g.large"
    purpose   = "application_cache"
  }
}
```

## Security Considerations

### 1. **Network Isolation**
- Services deploy to appropriate subnet tiers
- Security groups restrict access to consuming applications
- VPC endpoints for AWS services

### 2. **Access Control**
```hcl
# Database access limited to app subnets
resource "aws_security_group_rule" "rds_from_apps" {
  type                     = "ingress"
  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  source_security_group_id = data.terraform_remote_state.core.outputs.security_group_ids.app
  security_group_id        = aws_security_group.rds.id
}
```

### 3. **Secrets Management**
- Database credentials in AWS Secrets Manager
- Automatic rotation enabled
- Per-application database users

## Deployment Strategy

### 1. **Deploy Shared Services Early**
```bash
# After core network, before applications
cd shared-services/rds-databases
terraform apply

cd shared-services/elasticache
terraform apply
```

### 2. **Reference in Applications**
```hcl
# Applications consume shared services
data "terraform_remote_state" "shared_rds" {
  # Reference shared RDS state
}
```

## Monitoring & Alerting

### 1. **Centralized Monitoring**
- CloudWatch dashboards for all shared services
- Multi-application metrics aggregation
- Performance insights enabled

### 2. **Alerting Strategy**
```hcl
# RDS alerts
resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  alarm_name = "shared-rds-high-cpu"
  # Alert if any application is causing high CPU
}

# Cache alerts
resource "aws_cloudwatch_metric_alarm" "cache_memory" {
  alarm_name = "shared-cache-memory-usage"
  # Alert on overall memory pressure
}
```

## Scaling Considerations

### 1. **Database Scaling**
- Read replicas for read-heavy workloads
- Connection pooling (RDS Proxy)
- Automatic scaling for Aurora Serverless

### 2. **Cache Scaling**
- Redis cluster mode for horizontal scaling
- Separate clusters by usage pattern
- Memory-based auto-scaling

### 3. **Load Balancer Scaling**
- ALB automatically scales
- Multiple target groups per application
- Health check configurations

## Cost Management

### 1. **Right-Sizing**
- Monitor utilization metrics
- Adjust instance sizes based on actual usage
- Use Reserved Instances for predictable workloads

### 2. **Backup Strategy**
```hcl
# Optimized backup retention
backup_retention_period = 7  # dev
backup_retention_period = 30 # prod
```

### 3. **Scheduled Scaling**
- Scale down non-prod environments after hours
- Weekend shutdown schedules
- Development environment automation

## Best Practices

### 1. **Resource Naming**
```
example-{env}-shared-{service}-{resource}
example-prod-shared-rds-main
example-dev-shared-cache-sessions
```

### 2. **Tagging Strategy**
```hcl
tags = {
  Project      = "Example"
  Environment  = var.environment
  ServiceType  = "shared"
  Purpose      = "multi-tenant"
  CostCenter   = "platform"
}
```

### 3. **State Management**
Each shared service maintains its own state file under `shared-services/`

### 4. **Documentation**
- Document which applications use each service
- Maintain connection limits and usage guidelines
- Keep runbooks for operational procedures
