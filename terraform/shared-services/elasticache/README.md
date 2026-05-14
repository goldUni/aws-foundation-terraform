# Shared ElastiCache Service

Shared Redis and Memcached clusters for session storage, caching, and pub/sub messaging across Example applications.

## Architecture

- **Redis Clusters**: For session storage and pub/sub
- **Memcached Clusters**: For application-level caching
- **Multi-AZ**: High availability across availability zones
- **Security**: Encryption in transit and at rest

## Cache Clusters

### 1. Session Storage (Redis)
- **Purpose**: User session data
- **Applications**: User API, Order Service
- **Configuration**: Cluster mode disabled, Multi-AZ
- **TTL**: 24 hours for session data

### 2. Application Cache (Redis)
- **Purpose**: Frequently accessed data caching
- **Applications**: All applications
- **Configuration**: Cluster mode enabled for horizontal scaling
- **TTL**: Configurable per application

### 3. Fast Cache (Memcached)
- **Purpose**: High-performance object caching
- **Applications**: Analytics, reporting services
- **Configuration**: Multi-node cluster
- **TTL**: Short-lived cache (1-6 hours)

## Cost Optimization

### Right-Sizing
- Monitor memory utilization patterns
- Use appropriate node types for workload
- Reserved instances for predictable usage

### Lifecycle Management
```bash
# Development environment automation
# Scale down after hours
# Weekend shutdown schedules
```

## Deployment

```bash
cd shared-services/elasticache
terraform init
terraform apply -var-file=environments/prod.tfvars
```

## Best Practices

### 1. **Key Naming Conventions**
```
{service}:{type}:{identifier}
user-api:session:12345
order-service:cache:product_123
analytics:temp:daily_report
```

### 2. **TTL Management**
- Set appropriate TTLs for all keys
- Use different TTLs for different data types
- Monitor expired key cleanup

### 3. **Error Handling**
- Implement connection pooling
- Use connection pooling in applications
- Monitor connection limits
- Implement retry logic with exponential backoff

### 4. **Monitoring**
- Set up alerts for connection failures
- Monitor cache hit ratios
- Track memory usage trends
