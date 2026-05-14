# Shared ECR Registry Module

This module creates a centralized Amazon Elastic Container Registry (ECR) for all Example applications with automated lifecycle management and security features.

## Features

- **Application Repositories**: Individual repositories for each application
- **Base Image Repositories**: Shared base images (Node.js, Python, nginx, Alpine)
- **Lifecycle Policies**: Automatic cleanup to manage costs
- **Vulnerability Scanning**: Automatic security scanning on push
- **Encryption**: AES256 or KMS encryption for images
- **Cross-Account Access**: Support for multi-account deployments
- **IAM Integration**: Roles for CI/CD operations
- **Event Logging**: CloudWatch logging for registry events

## Usage

```hcl
module "ecr_registry" {
  source = "./modules/ecr-registry"

  project_name = "example"
  environment  = "dev"

  # Application repositories to create
  application_repositories = [
    "influxeed",
    "order-service",
    "user-service",
    "notification-service"
  ]

  # Base image repositories
  base_image_repositories = [
    "nodejs",
    "python",
    "nginx",
    "alpine"
  ]

  # Lifecycle configuration
  production_image_count  = 10
  staging_image_count     = 5
  development_image_count = 3
  untagged_image_days    = 1

  # Security
  scan_on_push     = true
  encryption_type  = "AES256"

  # CI/CD Integration
  create_ecr_operations_role = true
  ecr_operations_role_arns   = [
    "arn:aws:iam::123456789:role/CircleCI-Role"
  ]

  tags = {
    Project     = "example"
    Environment = "dev"
    Team        = "devops"
  }
}
```

## Repository Structure

The module creates repositories with the following naming convention:

### Application Repositories
- `example/influxeed`
- `example/order-service`
- `example/user-service`

### Base Image Repositories
- `example/base/nodejs`
- `example/base/python`
- `example/base/nginx`
- `example/base/alpine`

## Lifecycle Management

### Production Images
- Keeps last 10 images tagged with: `prod`, `production`, `release`
- Critical for rollback capabilities

### Staging Images
- Keeps last 5 images tagged with: `staging`, `stage`
- Balances testing needs with storage costs

### Development Images
- Keeps last 3 images tagged with: `dev`, `develop`, `feature`, `hotfix`
- Rapid iteration with minimal storage

### Untagged Images
- Deleted after 1 day
- Reduces storage costs from failed builds

## Security Features

### Vulnerability Scanning
- Automatic scanning on image push
- Integrates with AWS Security Hub
- Provides CVE information

### Access Control
- IAM-based access control
- Cross-account sharing capabilities
- Resource-based policies

### Encryption
- Images encrypted at rest
- Choice of AES256 or KMS encryption
- Transparent to applications

## CI/CD Integration

### Docker Login
```bash
# Use the output from the module
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789.dkr.ecr.us-east-1.amazonaws.com
```

### Build and Push
```bash
# Build your application
docker build -t example/myapp .

# Tag for ECR
docker tag example/myapp:latest 123456789.dkr.ecr.us-east-1.amazonaws.com/example/myapp:latest

# Push to ECR
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/example/myapp:latest
```

## Cost Optimization

1. **Lifecycle Policies**: Automatically delete old images
2. **Environment-based Retention**: Different policies for prod vs dev
3. **Base Image Sharing**: Reduce duplication across applications
4. **Vulnerability Scanning**: Identify and remove vulnerable images

## Monitoring

- ECR events logged to CloudWatch
- Repository metrics in CloudWatch
- Integration with AWS Config for compliance

## Outputs

The module provides comprehensive outputs for applications:

- Repository URLs for Docker operations
- Repository ARNs for IAM policies
- IAM role ARNs for CI/CD integration
- Docker login commands for convenience
