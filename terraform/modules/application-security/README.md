# Application Security Module

This module provides application-specific security services including KMS encryption keys, secrets management, and IAM policies for individual applications in the Example infrastructure.

## Features

### Application-Specific Encryption
- Dedicated KMS keys for database and secrets encryption
- Granular access control per application
- Automatic key rotation support
- Fallback to shared KMS keys when application keys are disabled

### Secrets Management
- Application-specific secrets in AWS Secrets Manager
- Application-specific parameters in Parameter Store
- Automatic database credential generation
- Hierarchical namespace organization

### Access Control
- IAM policies for application-specific resource access
- Cross-application shared resource access
- Least privilege principle enforcement
- ECS task role integration

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    Application Security                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌─────────────────┐  ┌─────────────────┐                      │
│  │ Application KMS │  │ Shared Resources│                      │
│  │                 │  │                 │                      │
│  │ • Database Key  │  │ • Shared Params │                      │
│  │ • Secrets Key   │  │ • Shared Secrets│                      │
│  │ • Auto Rotation │  │ • General KMS   │                      │
│  └─────────────────┘  └─────────────────┘                      │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │              Application Secrets & Parameters               │ │
│  │                                                             │ │
│  │  /example/prod/user-service/                              │ │
│  │  ├── jwt-secret                                             │ │
│  │  ├── api-credentials                                        │ │
│  │  ├── database-credentials                                   │ │
│  │  └── config/                                               │ │
│  │      ├── log-level                                          │ │
│  │      └── max-connections                                    │ │
│  └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │                     IAM Access Policy                       │ │
│  │                                                             │ │
│  │  • Application-specific secrets access                     │ │
│  │  • Shared resources access                                 │ │
│  │  • KMS decrypt permissions                                 │ │
│  │  • Parameter Store hierarchical access                     │ │
│  └─────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
```

## Usage

### Basic Usage

```hcl
module "app_security" {
  source = "../../modules/application-security"

  project_name     = "example"
  environment      = "dev"
  application_name = "user-service"

  # Reference shared KMS key from shared security services
  shared_kms_key_arn = module.shared_security.general_kms_key_arn

  tags = {
    Project = "example"
    Team    = "backend"
  }
}
```

### Full Configuration Example

```hcl
module "user_service_security" {
  source = "../../modules/application-security"

  project_name     = "example"
  environment      = "prod"
  application_name = "user-service"
  
  # KMS Configuration
  create_database_kms_key = true
  create_secrets_kms_key  = true
  enable_kms_key_rotation = true
  shared_kms_key_arn      = module.shared_security.general_kms_key_arn
  
  # Application roles that need access to KMS keys
  application_role_arns = [
    aws_iam_role.ecs_task_role.arn,
    aws_iam_role.ecs_execution_role.arn
  ]
  
  # Application-specific parameters
  application_parameters = {
    log_level = {
      type  = "String"
      value = "INFO"
    }
    max_db_connections = {
      type  = "String"
      value = "20"
    }
    jwt_expiry_hours = {
      type  = "String"
      value = "24"
    }
    feature_flags = {
      type  = "StringList"
      value = "email_verification,two_factor_auth"
    }
    # Secure parameter example
    encryption_salt = {
      type  = "SecureString"
      value = "randomly-generated-salt-value"
    }
  }
  
  # Application-specific secrets
  application_secret_names = [
    "jwt-secret",
    "oauth-client-credentials",
    "third-party-api-keys",
    "smtp-credentials"
  ]
  
  # Database credentials
  create_database_credentials_secret = true
  generate_database_password         = true
  database_username                  = "user_service"
  database_engine                    = "postgres"
  database_host                      = aws_rds_instance.user_service.endpoint
  database_port                      = 5432
  database_name                      = "user_service_db"
  
  tags = {
    Project     = "example"
    Environment = "prod"
    Team        = "backend"
    Service     = "user-service"
  }
}
```

## Integration with Application Resources

### Database Integration

```hcl
# Use application-specific KMS key for RDS encryption
resource "aws_rds_instance" "main" {
  identifier = "${var.application_name}-${var.environment}"
  
  # Use the application's database KMS key
  kms_key_id = module.app_security.effective_database_kms_key_id
  
  # Reference the generated database credentials
  manage_master_user_password = false
  username                   = var.database_username
  password                   = "placeholder" # Will be rotated by secrets manager
  
  tags = merge(var.tags, {
    Name = "${var.application_name}-${var.environment}-db"
  })
}

# Set up automatic credential rotation
resource "aws_secretsmanager_secret_rotation" "db_credentials" {
  count = module.app_security.database_credentials_secret_arn != null ? 1 : 0
  
  secret_id           = module.app_security.database_credentials_secret_arn
  rotation_lambda_arn = aws_lambda_function.rotate_db_credentials.arn
  
  rotation_rules {
    automatically_after_days = 30
  }
}
```

### ECS Service Integration

```hcl
# ECS Task Role with secrets access
resource "aws_iam_role" "ecs_task_role" {
  name = "${var.application_name}-${var.environment}-task-role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })
}

# Attach the application security policy
resource "aws_iam_role_policy_attachment" "secrets_access" {
  role       = aws_iam_role.ecs_task_role.name
  policy_arn = module.app_security.secrets_access_policy_arn
}

# ECS Task Definition with secrets
resource "aws_ecs_task_definition" "main" {
  family                   = "${var.application_name}-${var.environment}"
  network_mode            = "awsvpc"
  requires_compatibility  = ["FARGATE"]
  cpu                     = "256"
  memory                  = "512"
  execution_role_arn      = aws_iam_role.ecs_execution_role.arn
  task_role_arn          = aws_iam_role.ecs_task_role.arn
  
  container_definitions = jsonencode([
    {
      name  = var.application_name
      image = "${var.ecr_repository_url}:latest"
      
      # Environment variables from Parameter Store
      environment = [
        {
          name  = "LOG_LEVEL"
          value = "INFO"  # Will be overridden by Parameter Store
        }
      ]
      
      # Secrets from Secrets Manager
      secrets = [
        {
          name      = "DATABASE_URL"
          valueFrom = module.app_security.database_credentials_secret_arn
        },
        {
          name      = "JWT_SECRET"
          valueFrom = "${module.app_security.secrets_manager_path_prefix}jwt-secret"
        }
      ]
      
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.app.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}
```

### Application Code Integration

#### Reading Database Credentials

```python
import boto3
import json
import os

def get_database_credentials():
    """Retrieve database credentials from Secrets Manager"""
    secrets_client = boto3.client('secretsmanager')
    
    secret_name = f"example/{os.environ['ENVIRONMENT']}/{os.environ['APPLICATION_NAME']}/database-credentials"
    
    try:
        response = secrets_client.get_secret_value(SecretId=secret_name)
        credentials = json.loads(response['SecretString'])
        
        return {
            'host': credentials['host'],
            'port': credentials['port'],
            'username': credentials['username'],
            'password': credentials['password'],
            'database': credentials['dbname']
        }
    except Exception as e:
        print(f"Error retrieving database credentials: {e}")
        raise
```

#### Reading Application Parameters

```python
import boto3

def get_application_config():
    """Retrieve application configuration from Parameter Store"""
    ssm_client = boto3.client('ssm')
    
    app_path = f"/example/{os.environ['ENVIRONMENT']}/{os.environ['APPLICATION_NAME']}/"
    shared_path = f"/example/{os.environ['ENVIRONMENT']}/shared/"
    
    try:
        # Get application-specific parameters
        app_params = ssm_client.get_parameters_by_path(
            Path=app_path,
            Recursive=True,
            WithDecryption=True
        )
        
        # Get shared parameters
        shared_params = ssm_client.get_parameters_by_path(
            Path=shared_path,
            Recursive=True,
            WithDecryption=True
        )
        
        config = {}
        
        # Process application parameters
        for param in app_params['Parameters']:
            key = param['Name'].replace(app_path, '')
            config[key] = param['Value']
            
        # Process shared parameters (prefixed with 'shared_')
        for param in shared_params['Parameters']:
            key = f"shared_{param['Name'].replace(shared_path, '')}"
            config[key] = param['Value']
            
        return config
        
    except Exception as e:
        print(f"Error retrieving application config: {e}")
        raise
```

## Resource Naming Conventions

### KMS Keys
- Database: `{application-name}-{environment}-database-key`
- Secrets: `{application-name}-{environment}-secrets-key`

### KMS Aliases
- Database: `alias/{project-name}/{environment}/{application-name}/database`
- Secrets: `alias/{project-name}/{environment}/{application-name}/secrets`

### Parameter Store Hierarchy
```
/{project-name}/{environment}/{application-name}/
├── log-level
├── max-connections
├── feature-flags
└── config/
    └── nested-parameter
```

### Secrets Manager Hierarchy
```
{project-name}/{environment}/{application-name}/
├── jwt-secret
├── api-credentials
├── database-credentials
└── third-party-keys
```

## Security Best Practices

### 1. **Least Privilege Access**
- Each application can only access its own secrets and parameters
- Shared resources are explicitly granted
- KMS keys have application-specific policies

### 2. **Encryption at Rest**
- All secrets use KMS encryption
- Application-specific keys for sensitive data
- Shared key for less sensitive shared data

### 3. **Credential Rotation**
- Database passwords can be auto-generated
- Support for AWS Secrets Manager rotation
- No hardcoded credentials in configuration

### 4. **Audit and Monitoring**
- All secret access is logged via CloudTrail
- Parameter Store access tracking
- KMS key usage monitoring

## Cost Optimization

### KMS Key Strategy
- **Application Keys**: For applications with sensitive data or compliance requirements
- **Shared Keys**: For applications with lower security requirements or cost constraints
- Each KMS key costs $1/month, so consider your needs carefully

### Parameter Store Tiers
- Standard parameters: Free up to 10,000
- Advanced parameters: $0.05 per 10,000 API calls
- Use standard tier for most configuration values

This module provides a robust, scalable foundation for application security while maintaining cost efficiency and operational simplicity.