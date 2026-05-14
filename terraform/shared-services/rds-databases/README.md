# Shared RDS Database Example

This example demonstrates how to create a shared PostgreSQL database that multiple applications can use.

## Use Case

Instead of each application having its own RDS instance, this pattern creates a single, highly available database instance with:
- Multiple databases (one per application)
- Separate users with isolated permissions
- Centralized monitoring and backup
- Cost optimization through resource sharing

## Features

- **Multi-AZ Deployment**: Automatic failover for high availability
- **Automated Backups**: 30-day retention with point-in-time recovery
- **Performance Insights**: Database performance monitoring
- **Secrets Manager Integration**: Secure credential storage
- **Auto-scaling Storage**: Grows automatically based on usage
- **Enhanced Monitoring**: Detailed CloudWatch metrics

## Prerequisites

1. Core infrastructure deployed
2. PostgreSQL client installed locally (for initial setup)
3. Applications that need database access

## Deployment

1. Copy and configure the example variables:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. Edit `terraform.tfvars`:
   - Define application databases and users
   - Set instance class based on workload
   - Configure backup and maintenance windows
   - Adjust storage and IOPS settings

3. Deploy the database:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

## Adding Applications

To add a new application database:

1. Update `terraform.tfvars`
2. Apply the changes: `terraform apply`
3. The module will create the new database and user

## Connecting Applications

### From Application Code

1. Retrieve credentials from Secrets Manager
2. Update application security group
3. Use connection string format: `postgresql://username:password@shared-postgres.xxxxx.us-east-1.rds.amazonaws.com:5432/database_name`

## Monitoring

### CloudWatch Alarms

The following alarms are configured:
- **CPU Utilization**: Alerts when > 80%
- **Storage Space**: Alerts when < 50GB free
- **Connection Count**: Alerts when > 200 connections

### Performance Insights

Access Performance Insights in the RDS console to:
- View top SQL queries
- Analyze database load
- Identify performance bottlenecks

### Logs

PostgreSQL logs are exported to CloudWatch Logs:
- Log group: `/aws/rds/instance/shared-postgres/postgresql`
- Retention: 30 days

## Security Best Practices

1. **Use Secrets Manager**: Never hardcode passwords
2. **Principle of Least Privilege**: Each app gets only necessary permissions
3. **Network Isolation**: Database only accessible from VPC
4. **Encryption**: Data encrypted at rest and in transit
5. **Regular Updates**: Keep PostgreSQL version current

## Cost Optimization

- Use Reserved Instances for predictable workloads
- Monitor unused databases and remove them
- Adjust instance class based on actual usage
- Enable storage auto-scaling to avoid over-provisioning
