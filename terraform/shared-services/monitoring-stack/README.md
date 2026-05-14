# Shared Monitoring Stack Module

This module provides comprehensive monitoring, alerting, and observability capabilities for the entire Example infrastructure.

## Features

- **Multi-tier Alerting**: Critical, warning, and info alert channels
- **Centralized Dashboard**: Infrastructure overview with key metrics
- **Log Management**: Structured log groups with retention policies
- **Error Monitoring**: Automatic error detection and alerting
- **Cost Monitoring**: Budget alerts and spending tracking
- **Health Checks**: Application availability monitoring
- **Compliance**: AWS Config for resource compliance
- **Event Monitoring**: Infrastructure event tracking

## Alert Severities

### Critical Alerts
- Application failures
- Service outages
- Security incidents
- Budget overruns

### Warning Alerts
- High resource utilization
- Performance degradation
- Unusual activity patterns

### Info Alerts
- Deployments completed
- Scaling events
- Routine status updates

## Log Groups

The module creates structured log groups for different types of logs:

- `/example/{env}/applications` - Application logs
- `/example/{env}/infrastructure` - Infrastructure logs
- `/example/{env}/security` - Security-related logs
- `/example/{env}/access-logs` - Access and audit logs

## Cost Optimization

### Budget Alerts
- Monthly budget with 80% threshold
- Service-specific budgets
- Usage-based budgets for EC2

### Log Retention
- Configurable retention periods
- Automatic cleanup of old logs
- Cost-effective storage classes

### Resource Monitoring
- Identifies unused resources
- Tracks resource utilization
- Recommends optimizations

## Security Monitoring

### Compliance
- AWS Config rules for security standards
- Resource configuration tracking
- Compliance reporting

### Threat Detection
- Failed authentication monitoring
- Unusual network activity
- Security group change alerts

## Disaster Recovery

### Backup Monitoring
- Backup success/failure alerts
- RTO/RPO tracking
- Cross-region replication status

### Incident Response
- Automated escalation workflows
- Incident tracking integration
- Post-incident reporting

## Performance Tuning

### Threshold Configuration
Adjust alerting thresholds based on your needs:

```hcl
# Conservative thresholds for production
cpu_alarm_threshold    = 70
memory_alarm_threshold = 70
error_rate_threshold   = 5

# Relaxed thresholds for development
cpu_alarm_threshold    = 90
memory_alarm_threshold = 90
error_rate_threshold   = 20
```

## Deployment

```bash
cd shared-services/monitoring-stack
terraform init
terraform apply -var-file=environments/prod.tfvars
```

## Integration Examples

### CI/CD Integration
Monitor deployment success rates and integrate with your deployment pipeline

### Application Health Checks
Automated health monitoring across all application endpoints
