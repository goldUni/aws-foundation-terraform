# WebApp Application Infrastructure

This directory contains the Terraform configuration for the WebApp application - a NestJS-based web application with AI-powered features.

## Architecture Overview

The WebApp application is built with the following components:

### Core Infrastructure
- **PostgreSQL Database**: Optimized for NestJS/TypeORM with JSON operations and high concurrency
- **Redis Cluster**: Dual-purpose for queue management (DB 0) and application caching (DB 1)
- **ECS Fargate**: Containerized NestJS application with optional separate queue workers
- **Application Load Balancer**: HTTPS-enabled with SSL termination and health checks
- **S3 Storage**: File uploads, content storage, and application assets
- **CloudFront CDN**: Optional content delivery network for static assets

### Security & Secrets
- **Application Security Module**: Dedicated KMS keys and secrets management
- **AWS Secrets Manager**: OAuth credentials, API keys, database credentials, and application secrets
- **Parameter Store**: Application configuration parameters
- **IAM Roles**: Least-privilege access for ECS tasks and services

### Monitoring & Logging
- **CloudWatch Logs**: Application and infrastructure logging
- **CloudWatch Metrics**: Custom application metrics and alarms
- **Bull Board**: Optional queue monitoring dashboard
- **Health Checks**: Comprehensive ALB and container health monitoring

## Prerequisites

1. **Shared Infrastructure**: Ensure core-network and shared-services are deployed
2. **ECR Repository**: WebApp application repository must exist in shared-services
3. **SSL Certificate**: Valid SSL certificate in ACM for your domain
4. **Route 53**: Hosted zone for DNS management (optional)

## Quick Start

### 1. Initialize Terraform

```bash
# Navigate to the webapp application directory
cd applications/webapp

# Initialize Terraform
terraform init \
  -backend-config="bucket=your-terraform-state-bucket" \
  -backend-config="key=applications/webapp/dev/terraform.tfstate" \
  -backend-config="region=us-east-1"
```

### 2. Configure Variables

Update the environment-specific `.tfvars` file:

```bash
# Copy and customize for your environment
cp environments/dev.tfvars.example environments/dev.tfvars

# Edit the variables
vim environments/dev.tfvars
```

Key variables to configure:
- `domain_name`: Your application domain
- `ssl_certificate_arn`: SSL certificate ARN from ACM
- `terraform_state_bucket`: Your Terraform state bucket
- Database and Redis sizing based on environment needs

### 3. Plan and Apply

```bash
# Plan the deployment
terraform plan -var-file="environments/dev.tfvars"

# Apply the configuration
terraform apply -var-file="environments/dev.tfvars"
```

## Environment Configurations

### Development (`dev.tfvars`)
- Minimal resource allocation for cost optimization
- Single AZ deployment
- Debug logging enabled
- Bull Board monitoring accessible
- CloudFront disabled

### Staging (`staging.tfvars`)
- Production-like configuration with smaller resources
- Multi-AZ database deployment
- Separate queue workers enabled
- CloudFront CDN enabled
- Blue/green deployments enabled

### Production (`prod.tfvars`)
- High-availability, multi-AZ deployment
- Dedicated queue worker service
- Enhanced monitoring and alerting
- Bull Board access disabled for security
- Deletion protection enabled

## Application Secrets

The WebApp application requires the following secrets to be populated in AWS Secrets Manager after deployment:

### OAuth Providers
```json
// oauth-credentials
{
  "client_id": "your-client-id",
  "client_secret": "your-client-secret"
}
```

### API Keys
```bash
# AI Services
openai-api-key: "sk-..."
claude-api-key: "sk-ant-..."
perplexity-api-key: "pplx-..."

# Sentry Error Monitoring
sentry-dsn: "https://...@sentry.io/..."
```

### Payment Processing
```json
// stripe-api-keys
{
  "public_key": "pk_...",
  "secret_key": "sk_...",
  "webhook_secret": "whsec_..."
}
```

### Email Configuration
```json
// smtp-config
{
  "host": "smtp.gmail.com",
  "port": "587",
  "username": "your-email@gmail.com",
  "password": "your-app-password"
}
```

### Application Security
```bash
# JWT signing secret (generate random string)
jwt-secret: "your-jwt-secret-key"

# Webhook and monitoring secrets
webhook-secrets: {
  "bull_board_password": "secure-password-for-monitoring"
}
```

## Post-Deployment Steps

### 1. Populate Secrets

Use AWS CLI or Console to populate the secrets created by Terraform:

```bash
# Example: Update OAuth credentials
aws secretsmanager update-secret \
  --secret-id "example/dev/webapp/oauth" \
  --secret-string '{"client_id":"your-id","client_secret":"your-secret"}'
```

### 2. Database Initialization

Execute the generated SQL script to create application database user:

```bash
# Get the master database credentials
DB_PASSWORD=$(aws secretsmanager get-secret-value \
  --secret-id "example/dev/webapp/database-master-credentials" \
  --query SecretString --output text)

# Execute the user creation script
psql -h your-db-endpoint -U webapp_admin -d webapp_dev \
  -f create_app_user.sql
```

### 3. Deploy Application

Build and push your container image to ECR:

```bash
# Get ECR login
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin your-account.dkr.ecr.us-east-1.amazonaws.com

# Build and push
docker build -t webapp:dev .
docker tag webapp:dev your-account.dkr.ecr.us-east-1.amazonaws.com/webapp:dev
docker push your-account.dkr.ecr.us-east-1.amazonaws.com/webapp:dev

# Update ECS service
aws ecs update-service \
  --cluster dev-shared-cluster \
  --service dev-webapp \
  --force-new-deployment
```

## Monitoring and Troubleshooting

### Application Health

- **Health Check**: `https://your-domain.com/api/health`
- **API Documentation**: `https://your-domain.com/api/docs`
- **Bull Board** (dev/staging): `https://your-domain.com/admin/queues`

### CloudWatch Logs

```bash
# Application logs
aws logs tail /ecs/dev-webapp --follow

# Queue worker logs
aws logs tail /ecs/dev-webapp-queue-worker --follow

# Redis logs
aws logs tail /elasticache/dev-webapp/redis --follow
```

### Common Issues

1. **Container won't start**: Check secrets are populated and IAM permissions
2. **Database connection errors**: Verify security groups and database credentials
3. **Redis connection issues**: Check auth token and security group rules
4. **High memory usage**: Monitor queue depth and consider scaling workers

## Scaling Considerations

### Horizontal Scaling
- ECS auto-scaling based on CPU/memory metrics
- Separate queue workers for background processing
- Redis cluster mode for high-throughput scenarios

### Vertical Scaling
- Database instance classes can be upgraded
- ECS task CPU/memory can be increased
- Redis node types can be upgraded

## Security Best Practices

1. **Secrets Management**: All sensitive data stored in AWS Secrets Manager
2. **Encryption**: KMS encryption for databases, Redis, and S3
3. **Network Security**: Private subnets with security group isolation
4. **Access Control**: IAM roles with least-privilege permissions
5. **Monitoring**: CloudWatch alarms for security-relevant metrics

## Cost Optimization

### Development
- Use smaller instance types (`db.t3.small`, `cache.t3.micro`)
- Single AZ deployments
- Shorter log retention periods
- Disable CloudFront

### Production
- Reserved instances for predictable workloads
- S3 lifecycle policies for log retention
- CloudFront for reduced data transfer costs
- Auto-scaling to match actual demand

## Backup and Disaster Recovery

- **Database**: Automated backups with point-in-time recovery
- **Redis**: Daily snapshots in production
- **S3**: Cross-region replication for critical data
- **Infrastructure**: Terraform state backed up to S3

## Contributing

When making changes to this infrastructure:

1. Update the appropriate environment `.tfvars` file
2. Run `terraform plan` to review changes
3. Test in development environment first
4. Update this README if adding new components
5. Follow the established naming conventions

## Support

For issues or questions:
- Check CloudWatch logs and metrics
- Review AWS service status pages
- Consult the NestJS and WebApp application documentation
- Contact the DevOps team for infrastructure issues
