# Sanitization Guide

This guide helps you safely migrate code from your private `cloudrij-infrastructure` repository to the public `terraform-aws-foundation` repository.

## CRITICAL: What NOT to Include

### Absolutely Never Include

- [ ] AWS Account IDs
- [ ] Real domain names (cloudrij.com)
- [ ] Email addresses
- [ ] IP addresses (if internal/specific)
- [ ] Database credentials
- [ ] API keys or secrets
- [ ] Internal company names
- [ ] S3 bucket names (real ones)
- [ ] Certificate ARNs
- [ ] VPN configurations (real)
- [ ] Real git commit history (may contain secrets)

---

## Step-by-Step Sanitization Process

### 1. Find and Replace

Use these find/replace operations across all files:

#### Company/Project Branding

```bash
# Find: cloudrij
# Replace with: example / acme / mycompany

find . -type f -name "*.tf" -o -name "*.md" | xargs sed -i '' 's/cloudrij/example/g'
find . -type f -name "*.tf" -o -name "*.md" | xargs sed -i '' 's/Cloudrij/Example/g'
```

#### Domain Names

```bash
# Find: cloudrij.com
# Replace with: example.com

find . -type f -name "*.tf" -o -name "*.md" | xargs sed -i '' 's/cloudrij\.com/example.com/g'
```

#### Email Addresses

```bash
# Find: staging@cloudrij.com
# Replace with: no-reply@example.com

find . -type f -name "*.tfvars*" | xargs sed -i '' 's/@cloudrij\.com/@example.com/g'
```

#### S3 Bucket Names

Make them variable-based:

```hcl
# Before:
terraform_state_bucket = "cloudrij-terraform-state-staging"

# After:
terraform_state_bucket = "${var.project_name}-terraform-state-${var.environment}"
# Or just use a placeholder:
terraform_state_bucket = "your-company-terraform-state-staging"
```

### 2. Parameterize Hardcoded Values

#### AWS Account IDs

```hcl
# Before:
certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/abc123"

# After:
certificate_arn = var.certificate_arn
# Or use a data source:
data "aws_acm_certificate" "main" {
  domain   = var.domain_name
  statuses = ["ISSUED"]
}
```

#### ARNs

```hcl
# Before:
secrets = {
  DATABASE_PASSWORD = "arn:aws:secretsmanager:us-east-1:123456789012:secret:myapp/db-password"
}

# After:
secrets = {
  DATABASE_PASSWORD = "${data.aws_secretsmanager_secret.db_password.arn}"
}
```

### 3. Create Template Files

For all `.tfvars` files:

```bash
# Create .example versions
cp environments/staging.tfvars environments/staging.tfvars.example

# Then sanitize the .example file
vim environments/staging.tfvars.example
```

Example sanitized `.tfvars.example`:

```hcl
# environments/staging.tfvars.example

# Basic Configuration
environment = "staging"
aws_region  = "us-east-1"

# Domain Configuration
domain_name            = "staging-app.example.com"  # Your domain here
ssl_certificate_arn    = ""  # Leave empty or provide your certificate ARN

# Database Configuration
db_instance_class      = "db.t3.medium"
db_allocated_storage   = 50
db_name               = "app_staging"
db_username           = "app_admin"  # Change this
enable_multi_az       = true

# Container Image
container_image_tag = "latest"

# Tags
tags = {
  Project     = "YourProject"     # Update this
  Environment = "Staging"
  Owner       = "DevOps Team"     # Update this
  ManagedBy   = "Terraform"
}
```

### 4. Remove Sensitive Documentation

Check these files for company-specific information:

- [ ] `TROUBLESHOOTING-CHECKLIST.md` - Remove internal incidents
- [ ] `MIGRATION-GUIDE.md` - Remove company-specific migrations
- [ ] `CIRCLECI-IMPORT-FIX.md` - Remove account-specific details
- [ ] Any `*-FIX.md` files - Generalize or remove
- [ ] Scripts in `scripts/` - Remove hardcoded values

### 5. Clean Untracked Files

Your private repo has many untracked files that shouldn't be migrated:

```bash
# Files to NOT migrate:
- APPLY-NACL-FIX.md
- CHANGES-TO-COMMIT.md
- CIRCLECI-IMPORT-FIX.md
- COMMIT-SUMMARY.md
- FIX-IAM-POLICY.md
- IMPORT-ECR-REPOS.md
- MIGRATION-GUIDE.md (unless sanitized)
- PUBLIC-NACL-UDP-FIX.md
- TROUBLESHOOTING-CHECKLIST.md (unless sanitized)
- applications/insposting/cloudflare-tunnel/
- core-network/temp-*.txt
- core-network/*.ovpn (VPN configs!)
- scripts/*.sh (most are environment-specific)
```

### 6. Sanitize Git History

**Option A: Start Fresh (Recommended)**

```bash
cd terraform-aws-foundation
git init
git add .
git commit -m "Initial commit of Terraform AWS Foundation"
```

**Option B: Filter History (Advanced)**

Only if you want to preserve commit history:

```bash
# Use BFG Repo Cleaner
brew install bfg

# Remove secrets
bfg --delete-files credentials.txt
bfg --replace-text passwords.txt  # File containing secret strings to replace

# Clean git history
git reflog expire --expire=now --all
git gc --prune=now --aggressive
```

---

## File-by-File Migration Checklist

### Core Network Layer

```bash
cd cloudrij-infrastructure/core-network
```

Files to migrate:
- [ ] `main.tf` -Sanitize VPC CIDR if internal
- [ ] `variables.tf` -Update descriptions, remove defaults
- [ ] `outputs.tf` -Should be safe
- [ ] `backend.tf` -Replace bucket name with variable
- [ ] `locals.tf` -Check for hardcoded values
- [ ] `modules/` -Review each module

Files to review carefully:
- [ ] `modules/vpn/` - May contain sensitive VPN configs
- [ ] `modules/vpc-peering/` - May have account IDs

### Shared Services Layer

```bash
cd cloudrij-infrastructure/shared-services
```

Files to migrate:
- [ ] `main.tf` -Check remote state references
- [ ] `ecr-registry/` -Repository names
- [ ] `ecs-cluster/` -Generally safe
- [ ] `monitoring-stack/` -Check budget values
- [ ] `s3-infrastructure/` -Bucket names

### Applications Layer

```bash
cd cloudrij-infrastructure/applications
```

**Strategy**: Pick ONE application to use as a template, sanitize it heavily.

Recommended: Use `forward` as the template since you have it open.

Files to sanitize:
- [ ] `main.tf`
- [ ] `variables.tf`
- [ ] `ecs.tf` - Check image URLs
- [ ] `database.tf` - Good as-is
- [ ] `redis.tf` - Good as-is
- [ ] `alb.tf` - Check domain names
- [ ] `iam.tf` - Review policies
- [ ] `s3.tf` - Bucket names
- [ ] `environments/*.tfvars` - HEAVY sanitization needed

---

## Automated Sanitization Script

Create a script to help:

```bash
#!/bin/bash
# sanitize.sh

set -e

echo "Starting sanitization..."

# Replace company name
find . -type f \( -name "*.tf" -o -name "*.md" -o -name "*.tfvars" \) -exec sed -i '' 's/cloudrij/example/g' {} +
find . -type f \( -name "*.tf" -o -name "*.md" -o -name "*.tfvars" \) -exec sed -i '' 's/Cloudrij/Example/g' {} +

# Replace domain
find . -type f \( -name "*.tf" -o -name "*.md" -o -name "*.tfvars" \) -exec sed -i '' 's/cloudrij\.com/example.com/g' {} +

# Find potential AWS account IDs
echo "Checking for AWS account IDs..."
grep -r "arn:aws:.*:[0-9]\{12\}" . --include="*.tf" --include="*.tfvars" || true

# Find potential secrets
echo "Checking for potential secrets..."
grep -ri "password\|secret\|key" . --include="*.tfvars" || true

echo "Sanitization complete. Please review the changes!"
```

---

## Validation Checklist

Before making the repo public:

### Code Review
- [ ] No AWS account IDs in code
- [ ] No hardcoded credentials
- [ ] No internal IP addresses
- [ ] No company-specific branding
- [ ] All `.tfvars` files are `.example` versions
- [ ] No real certificate ARNs
- [ ] No real S3 bucket names
- [ ] No real domain names

### Documentation Review
- [ ] README is general-purpose
- [ ] No internal incidents or troubleshooting
- [ ] No company-specific deployment processes
- [ ] Examples use placeholder values
- [ ] Screenshots don't show account IDs

### Git Review
- [ ] Fresh git history (or cleaned)
- [ ] No sensitive commits
- [ ] `.gitignore` is comprehensive
- [ ] No large files (old state files, etc.)

### Security Scan
```bash
# Run security scanners
tfsec .
checkov -d .

# Check for secrets
git secrets --scan

# Check for hardcoded IPs/domains
grep -r "[0-9]\{1,3\}\.[0-9]\{1,3\}\.[0-9]\{1,3\}\.[0-9]\{1,3\}" . --include="*.tf"
grep -r "\.cloudrij\.com" . --include="*"
```

---

## Testing Before Publishing

1. **Clone the public repo**
   ```bash
   cd /tmp
   git clone /path/to/terraform-aws-foundation test-clone
   cd test-clone
   ```

2. **Try to deploy in a test AWS account**
   ```bash
   cd terraform/core-network
   cp environments/dev.tfvars.example environments/test.tfvars
   # Edit test.tfvars with test account values
   terraform init
   terraform plan -var-file=environments/test.tfvars
   ```

3. **Check documentation**
   - Can a stranger follow the README?
   - Are all prerequisites listed?
   - Do examples work?

---

## Migration Workflow

Recommended order:

1. [x] Complete this sanitization guide
2. [x] Set up directory structure (already done!)
3. [ ] Copy and sanitize core-network layer
4. [ ] Copy and sanitize shared-services layer
5. [ ] Copy ONE application as template (forward)
6. [ ] Create example configurations
7. [ ] Write comprehensive documentation
8. [ ] Run security scans
9. [ ] Test deployment in clean AWS account
10. [ ] Peer review by colleague
11. [ ] Publish to GitHub!

---

## Need Help?

If you're unsure whether something should be public:

- **When in doubt, leave it out**
- Ask a colleague to review
- Use placeholder values
- Parameterize everything

---

**Remember**: Once published, it's public forever. Take your time to sanitize properly!
