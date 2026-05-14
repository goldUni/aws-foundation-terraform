# Shared Load Balancers

Shared Application and Network Load Balancers for routing traffic to multiple Example applications with SSL termination and advanced routing capabilities.

## Architecture

- **Application Load Balancer (ALB)**: HTTP/HTTPS traffic with advanced routing
- **Network Load Balancer (NLB)**: TCP/UDP traffic for high-performance applications
- **SSL Termination**: Centralized certificate management
- **Multi-Application Routing**: Host-based and path-based routing

## Load Balancers

### 1. Main Application Load Balancer
- **Purpose**: HTTP/HTTPS traffic for web applications
- **Applications**: User API, Order Service, Admin Dashboard
- **Features**: SSL termination, WAF integration, sticky sessions
- **Routing**: Host-based routing (api.example.com, orders.example.com)

### 2. Internal Application Load Balancer
- **Purpose**: Internal service-to-service communication
- **Applications**: Microservices mesh, internal APIs
- **Features**: Internal-only, service discovery integration
- **Routing**: Path-based routing (/users, /orders, /payments)

### 3. Network Load Balancer
- **Purpose**: High-performance TCP traffic
- **Applications**: Payment Gateway, Database connections
- **Features**: Ultra-low latency, static IP addresses
- **Protocol**: TCP, TLS passthrough

## Security

### Security Groups
- Ingress rules for HTTP (80) and HTTPS (443)
- Egress rules for all traffic
- Instance-specific rules for backend applications

### Access Logging
- ALB access logs stored in S3
- Prefix: `alb-access-logs`
- Enabled by default

## High Availability

### Multi-AZ Deployment
- Deploy across all public subnets
- Automatic failover
- Enable deletion protection

### Health Checks
- Application-level health checks
- Custom health check endpoints
- Automatic target deregistration
- Graceful connection draining

## Cost Optimization

### Reserved Capacity
- Use reserved load balancer capacity for predictable traffic
- Monitor LCU (Load Balancer Capacity Unit) usage
- Optimize target group health check intervals

## Deployment

```bash
cd shared-services/load-balancers
terraform init
terraform apply -var-file=environments/prod.tfvars
```

## Best Practices

### 1. **Routing Strategy**
- Use host-based routing for different services
- Use path-based routing for API versioning
- Implement blue-green deployments with weighted routing

### 2. **Health Checks**
- Use application-specific health check endpoints
- Set appropriate timeout and interval values
- Monitor health check response codes

### 3. **SSL/TLS**
- Use ACM for certificate management
- Implement HSTS headers
- Regular security policy updates

### 4. **Monitoring**
- Set up comprehensive CloudWatch alarms
- Use AWS X-Ray for distributed tracing
- Implement custom metrics for business logic
