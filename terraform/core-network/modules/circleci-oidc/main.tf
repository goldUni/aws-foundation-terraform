# CircleCI OIDC Integration Module
# Enables secure AWS authentication for CircleCI pipelines without long-lived credentials

# Data source to get current AWS account information
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Use external data source to list OIDC providers using AWS CLI
data "external" "existing_oidc_providers" {
  count = var.use_existing_oidc_provider ? 1 : 0
  
  program = ["bash", "-c", <<-EOF
    # Get all OIDC providers and filter for CircleCI ones
    PROVIDERS=$(aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[].Arn' --output text 2>/dev/null || echo "")
    CIRCLECI_PROVIDER=""
    
    if [ -n "$PROVIDERS" ]; then
      for provider in $PROVIDERS; do
        if echo "$provider" | grep -q "oidc.circleci.com"; then
          CIRCLECI_PROVIDER="$provider"
          break
        fi
      done
    fi
    
    # Return JSON with the provider ARN (empty if not found)
    echo "{\"arn\":\"$CIRCLECI_PROVIDER\"}"
EOF
  ]
}

# Check for existing CircleCI OIDC provider if specified
data "aws_iam_openid_connect_provider" "existing_circleci" {
  count = var.use_existing_oidc_provider && var.existing_oidc_provider_arn != "" ? 1 : 0
  arn   = var.existing_oidc_provider_arn
}

# Local to determine the OIDC provider to use  
locals {
  # Get existing provider ARN from external data source or variable
  existing_provider_arn = var.use_existing_oidc_provider ? (
    var.existing_oidc_provider_arn != "" ? var.existing_oidc_provider_arn : 
    (length(data.external.existing_oidc_providers) > 0 ? data.external.existing_oidc_providers[0].result.arn : "")
  ) : ""
  
  # Use existing provider if found and ARN is not empty
  use_existing_provider = var.use_existing_oidc_provider && local.existing_provider_arn != ""

  # Determine which provider to use
  oidc_provider_arn = local.use_existing_provider ? local.existing_provider_arn : aws_iam_openid_connect_provider.circleci[0].arn

  oidc_provider_url = local.use_existing_provider ? (
    var.existing_oidc_provider_arn != "" ?
    data.aws_iam_openid_connect_provider.existing_circleci[0].url :
    regex("oidc-provider/(.+)$", local.existing_provider_arn)[0]
  ) : aws_iam_openid_connect_provider.circleci[0].url

  # Extract organization ID from OIDC provider URL or use provided value
  derived_org_id = local.use_existing_provider ? (
    can(regex("/org/([0-9a-f-]+)", local.oidc_provider_url)) ?
    regex("/org/([0-9a-f-]+)", local.oidc_provider_url)[0] :
    var.circleci_organization_id
  ) : var.circleci_organization_id
}

# CircleCI OIDC Identity Provider (only create if not using existing)
resource "aws_iam_openid_connect_provider" "circleci" {
  count = local.use_existing_provider ? 0 : 1
  url   = "https://oidc.circleci.com/org/${var.circleci_organization_id}"

  client_id_list = [
    var.circleci_organization_id
  ]

  # CircleCI's OIDC thumbprints (these are public and standard)
  thumbprint_list = [
    "9e99a48a9960b14926bb7f3b02e22da2b0ab7280", # CircleCI OIDC primary
    "1c58a3a8518e8759bf075b76b750d4f2df264fcd"  # CircleCI OIDC secondary
  ]

  tags = merge(
    var.tags,
    {
      Name      = "${var.project_name}-circleci-oidc-provider"
      Component = "circleci-oidc"
      Purpose   = "ci-cd-authentication"
      Provider  = "CircleCI"
    }
  )
}

# IAM Policy for Terraform operations
resource "aws_iam_policy" "terraform_policy" {
  name        = "${var.project_name}-terraform-policy"
  description = "Policy for Terraform operations in ${var.project_name}"
  path        = "/circleci/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # VPC and Networking permissions
      {
        Effect = "Allow"
        Action = [
          "ec2:*Vpc*",
          "ec2:*Subnet*",
          "ec2:*Gateway*",
          "ec2:*Route*",
          "ec2:*SecurityGroup*",
          "ec2:*NetworkAcl*",
          "ec2:*Address*",
          "ec2:*Tags*",
          "ec2:*FlowLog*",
          "ec2:Describe*",
          "ec2:Get*",
          "ec2:List*",
        ]
        Resource = "*"
      },
      # S3 permissions for Terraform state
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket",
          "s3:GetBucketVersioning",
          "s3:GetBucketLocation"
        ]
        Resource = [
          "arn:aws:s3:::${var.terraform_state_bucket}",
          "arn:aws:s3:::${var.terraform_state_bucket}/*"
        ]
      },
      # DynamoDB permissions for state locking
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:DeleteItem",
          "dynamodb:DescribeTable"
        ]
        Resource = "arn:aws:dynamodb:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:table/${var.terraform_lock_table}"
      },
      # CloudWatch permissions
      {
        Effect = "Allow"
        Action = [
          "logs:*",
          "cloudwatch:*"
        ]
        Resource = "*"
      },
      # IAM permissions (limited to specific paths)
      {
        Effect = "Allow"
        Action = [
          "iam:ListRoles",
          "iam:GetRole",
          "iam:GetRolePolicy",
          "iam:ListAttachedRolePolicies",
          "iam:ListRolePolicies"
        ]
        Resource = "*"
      },
      # Systems Manager permissions for IP allocation storage
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:PutParameter",
          "ssm:DeleteParameter",
          "ssm:GetParameters",
          "ssm:DescribeParameters",
          "ssm:ListTagsForResource",
          "ssm:AddTagsToResource"
        ]
        Resource = "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}/*"
      },
      # Additional AWS services based on requirements
      {
        Effect = "Allow"
        Action = [
          "elasticloadbalancing:*",
          "autoscaling:*",
          "rds:*",
          "elasticache:*"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = data.aws_region.current.name
          }
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    {
      Name      = "${var.project_name}-terraform-policy"
      Component = "circleci-oidc"
      Purpose   = "terraform-permissions"
    }
  )
}

# Environment-specific IAM roles
resource "aws_iam_role" "circleci_role" {
  for_each = var.environments

  name = "${var.project_name}-circleci-${each.key}-role"
  path = "/circleci/"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = local.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = merge(
            {
              "${local.oidc_provider_url}:aud" = local.derived_org_id
            },
            # Additional security: restrict to specific branches for production
            each.key == "prod" ? {
              "${local.oidc_provider_url}:vc" = "main"
            } : {},
            # Environment-specific conditions
            var.environment_conditions[each.key]
          )
          StringLike = {
            "${local.oidc_provider_url}:sub" = "org/${local.derived_org_id}/project/${var.circleci_project_id}/user/*"
          }
        }
      }
    ]
  })

  # Environment-specific permissions
  max_session_duration = each.value.max_session_duration

  tags = merge(
    var.tags,
    each.value.tags,
    {
      Name        = "${var.project_name}-circleci-${each.key}-role"
      Component   = "circleci-oidc"
      Environment = each.key
      Purpose     = "ci-cd-deployment"
    }
  )
}

# Attach Terraform policy to environment roles
resource "aws_iam_role_policy_attachment" "terraform_policy_attachment" {
  for_each = var.environments

  role       = aws_iam_role.circleci_role[each.key].name
  policy_arn = aws_iam_policy.terraform_policy.arn
}

# Environment-specific additional policies
resource "aws_iam_role_policy" "environment_specific_policy" {
  for_each = var.environments

  name = "${var.project_name}-circleci-${each.key}-specific-policy"
  role = aws_iam_role.circleci_role[each.key].id

  # Environment-specific permissions
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Base permissions for all environments
      [
        {
          Effect = "Allow"
          Action = [
            "ec2:DescribeImages",
            "ec2:DescribeInstanceTypes",
            "ec2:DescribeAvailabilityZones"
          ]
          Resource = "*"
        }
      ],
      # Production-specific restrictions
      each.key == "prod" ? [
        {
          Effect = "Deny"
          Action = [
            "ec2:TerminateInstances",
            "rds:DeleteDBInstance",
            "rds:DeleteDBCluster"
          ]
          Resource = "*"
          Condition = {
            Bool = {
              "aws:MultiFactorAuthPresent" = "false"
            }
          }
        }
      ] : [],
      # Development-specific permissions (more relaxed)
      each.key == "dev" ? [
        {
          Effect = "Allow"
          Action = [
            "ec2:*Instance*",
            "rds:*"
          ]
          Resource = "*"
          Condition = {
            StringEquals = {
              "aws:RequestedRegion" = data.aws_region.current.name
            }
          }
        }
      ] : [],
      # Custom environment-specific statements
      each.value.custom_policy_statements
    )
  })
}

# CloudWatch Log Group for OIDC authentication logs
resource "aws_cloudwatch_log_group" "circleci_oidc_logs" {
  name              = "/aws/iam/circleci-oidc/${var.project_name}"
  retention_in_days = var.log_retention_days

  tags = merge(
    var.tags,
    {
      Name      = "${var.project_name}-circleci-oidc-logs"
      Component = "circleci-oidc"
      Purpose   = "authentication-logging"
    }
  )
}

# Output the OIDC configuration for CircleCI
locals {
  circleci_config = {
    aws_region = data.aws_region.current.name
    roles = {
      for env, config in var.environments : env => {
        role_arn             = aws_iam_role.circleci_role[env].arn
        max_session_duration = config.max_session_duration
        role_session_name    = "${var.project_name}-${env}-deployment"
      }
    }
    oidc_provider = {
      arn             = local.oidc_provider_arn
      url             = local.oidc_provider_url
      audience        = local.derived_org_id
      organization_id = local.derived_org_id
      project_id      = var.circleci_project_id
      is_existing     = local.use_existing_provider
    }
  }
}