# Shared ECS Cluster Module

This module creates a shared Amazon ECS cluster that can be used by multiple applications while maintaining service-level isolation.

## Features

- **ECS Cluster with Fargate**: Serverless container platform
- **Fargate Spot**: Cost optimization with spot instances
- **Container Insights**: Built-in monitoring and observability
- **Service Discovery**: AWS Cloud Map for internal service communication
- **Security Groups**: Default networking rules for ECS tasks
- **IAM Roles**: Shared execution roles with appropriate permissions
- **CloudWatch Alarms**: Monitoring for CPU and memory utilization

## Usage

```hcl
module "ecs_cluster" {
  source = "./modules/ecs-cluster"

  project_name            = "example"
  environment            = "dev"
  region                 = "us-east-1"
  terraform_state_bucket = "example-terraform-state-123456789-dev"

  # Capacity configuration
  enable_fargate_spot    = true
  fargate_weight         = 1
  fargate_spot_weight    = 4

  # Monitoring
  enable_cluster_alarms  = true
  cpu_alarm_threshold    = 80
  memory_alarm_threshold = 80
  alarm_sns_topic_arn    = "arn:aws:sns:us-east-1:123456789:alerts"

  tags = {
    Project     = "example"
    Environment = "dev"
    Team        = "devops"
  }
}
```

## Capacity Providers

The cluster supports two capacity providers:

1. **FARGATE** (weight: 1) - Standard Fargate instances
2. **FARGATE_SPOT** (weight: 4) - Spot instances for cost savings (80% discount)

This configuration means 80% of tasks will use Spot instances, providing significant cost savings while maintaining availability.

## Service Discovery

When enabled, creates a private DNS namespace (`{environment}.{project_name}.local`) that allows services to discover each other by name instead of IP addresses.

## Security

- Tasks run with least-privilege IAM roles
- Security groups restrict network access appropriately
- Secrets Manager and Parameter Store integration for secure configuration

## Monitoring

- Container Insights for detailed metrics
- CloudWatch alarms for CPU and memory utilization
- Centralized logging to CloudWatch Logs

## Cost Optimization

- Fargate Spot instances provide up to 70% cost savings
- Right-sized capacity providers based on workload requirements
- Log retention policies to manage storage costs

## Outputs

The module outputs essential information for applications:

- Cluster ARN and name
- IAM role ARNs for task execution
- Security group IDs
- Service discovery namespace details

Applications can reference these outputs to deploy services to the shared cluster.
