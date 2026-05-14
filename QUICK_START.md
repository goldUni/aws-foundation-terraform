# Quick Start Guide

Get up and running with your public repository in under 30 minutes!

## Phase 1: Prepare (5 minutes)

1. **Read the sanitization guide**
   ```bash
   cd terraform-aws-foundation
   open SANITIZATION_GUIDE.md
   ```

2. **Install required tools**
   ```bash
   # Security scanners
   brew install tfsec
   pip install checkov

   # Documentation
   brew install terraform-docs
   ```

## Phase 2: Migrate Core Files (1-2 hours)

### Option A: Automated (Faster)

```bash
# Create a sanitization script
cat > sanitize.sh << 'EOF'
#!/bin/bash
set -e

# Replace company names
find . -type f \( -name "*.tf" -o -name "*.md" \) -exec sed -i '' 's/cloudrij/example/g' {} +
find . -type f \( -name "*.tf" -o -name "*.md" \) -exec sed -i '' 's/Cloudrij/Example/g' {} +

# Replace domains
find . -type f \( -name "*.tf" -o -name "*.md" \) -exec sed -i '' 's/cloudrij\.com/example.com/g' {} +

echo "Basic sanitization complete!"
echo "Please manually review for account IDs, ARNs, and secrets"
EOF

chmod +x sanitize.sh
```

### Option B: Manual (More Thorough)

**Step 1: Copy core-network**
```bash
# From your private infrastructure repository root
cp -r core-network/* ../terraform-aws-foundation/terraform/core-network/

cd ../terraform-aws-foundation/terraform/core-network
```

**Step 2: Find and replace**
```bash
# Company name
find . -type f -name "*.tf" | xargs sed -i '' 's/cloudrij/example/g'

# Domain
find . -type f -name "*.tf" | xargs sed -i '' 's/cloudrij\.com/example.com/g'

# Check for account IDs
grep -r "[0-9]\{12\}" . --include="*.tf" || echo "No account IDs found"

# Check for secrets
grep -ri "arn:aws:" . --include="*.tf" | grep -v "data\|aws_" || echo "Clean"
```

**Step 3: Manual review**
- Open each `.tf` file
- Look for hardcoded values
- Replace with variables
- Add comments explaining complex logic

## Phase 3: Security Check (15 minutes)

```bash
cd terraform-aws-foundation

# Run security scans
tfsec terraform/
checkov -d terraform/

# Check for secrets in git history
git log -p | grep -i "password\|secret\|key" || echo "No secrets in commits"

# Validate Terraform
cd terraform/core-network
terraform init
terraform validate
```

## Phase 4: Document (30 minutes)

1. **Add module READMEs**
   ```bash
   cd terraform/core-network/modules/vpc
   terraform-docs markdown table . > README.md
   ```

2. **Create architecture diagram**
   - Use https://app.diagrams.net/
   - Save as `.png` in `docs/diagrams/`
   - Reference in main README

3. **Add examples**
   ```bash
   mkdir -p examples/simple-webapp
   # Add example usage
   ```

## Phase 5: Final Checks (10 minutes)

### Checklist

```bash
# Run this verification script
cat > verify.sh << 'EOF'
#!/bin/bash

echo "Running pre-publication checks..."

# Check for company name
if grep -r "cloudrij" . --include="*.tf" --include="*.md" 2>/dev/null; then
  echo "FAIL: Found 'cloudrij' - please sanitize"
  exit 1
else
  echo "PASS: No company references"
fi

# Check for account IDs
if grep -r "arn:aws:.*:[0-9]\{12\}" . --include="*.tf" 2>/dev/null; then
  echo "WARNING: Found potential account IDs - please review"
else
  echo "PASS: No account IDs found"
fi

# Check for .tfvars without .example
if find . -name "*.tfvars" ! -name "*.example" 2>/dev/null | grep -q .; then
  echo "FAIL: Found .tfvars files without .example suffix"
  exit 1
else
  echo "PASS: All tfvars are examples"
fi

# Check for required files
for file in README.md LICENSE .gitignore; do
  if [ -f "$file" ]; then
    echo "PASS: $file exists"
  else
    echo "FAIL: $file missing"
    exit 1
  fi
done

echo ""
echo "All checks passed! Ready to publish."
EOF

chmod +x verify.sh
./verify.sh
```

## Phase 6: Publish to GitHub (5 minutes)

```bash
cd terraform-aws-foundation

# Initialize git (if not already done)
git init
git add .
git commit -m "Initial commit: Terraform AWS Foundation

Enterprise-grade AWS infrastructure template with layered architecture.

Features:
- Multi-tier VPC with 3 AZ support
- ECS/RDS/ElastiCache patterns
- Comprehensive security controls
- Production-ready monitoring
- Detailed documentation"

# Create GitHub repository (using gh CLI)
gh repo create terraform-aws-foundation \
  --public \
  --source=. \
  --description "Enterprise-grade AWS infrastructure foundation using Terraform" \
  --remote=origin

# Add topics for discoverability
gh repo edit --add-topic terraform
gh repo edit --add-topic aws
gh repo edit --add-topic infrastructure-as-code
gh repo edit --add-topic devops
gh repo edit --add-topic ecs
gh repo edit --add-topic vpc
gh repo edit --add-topic aws-infrastructure

# Push to GitHub
git branch -M main
git push -u origin main
```

## Phase 7: Polish (Optional, 1-2 hours)

### Add GitHub Features

**1. Create Issues Templates**
```bash
mkdir -p .github/ISSUE_TEMPLATE

cat > .github/ISSUE_TEMPLATE/bug_report.md << 'EOF'
---
name: Bug Report
about: Report a bug or issue
title: '[BUG] '
labels: bug
---

**Describe the bug**
A clear description of the bug.

**To Reproduce**
Steps to reproduce the behavior.

**Expected behavior**
What you expected to happen.

**Environment:**
- Terraform version:
- AWS provider version:
- OS:

**Additional context**
Any other context about the problem.
EOF
```

**2. Add Pull Request Template**
```bash
cat > .github/PULL_REQUEST_TEMPLATE.md << 'EOF'
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Refactoring

## Testing
How did you test this?

## Checklist
- [ ] Code follows style guidelines
- [ ] Documentation updated
- [ ] Terraform validate passes
- [ ] Security scan clean
EOF
```

**3. Add GitHub Actions** (optional)
```bash
mkdir -p .github/workflows

cat > .github/workflows/terraform-validate.yml << 'EOF'
name: Terraform Validation

on: [push, pull_request]

jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - uses: hashicorp/setup-terraform@v2
        with:
          terraform_version: 1.5.0

      - name: Terraform Format Check
        run: terraform fmt -check -recursive

      - name: Terraform Validate
        run: |
          cd terraform/core-network
          terraform init -backend=false
          terraform validate
EOF
```

### Promote Your Work

**Update LinkedIn**
```
Excited to share my latest open-source project: Terraform AWS Foundation!

A production-ready infrastructure template that implements enterprise best practices:
- Layered architecture (network > platform > apps)
- Multi-AZ HA deployment
- Comprehensive security controls
- Complete documentation

Perfect for startups scaling to production or teams adopting IaC best practices.

Check it out: https://github.com/yourusername/terraform-aws-foundation

#Terraform #AWS #DevOps #InfrastructureAsCode #CloudEngineering
```

**Write a Blog Post**

Topics to cover:
- Why you created this
- Architecture decisions and trade-offs
- Lessons learned from production
- How to use it
- Future roadmap

**Create a Demo Video**

Record a quick walkthrough:
- 2-3 minutes max
- Show deployment from scratch
- Highlight key features
- Upload to YouTube

---

## Resources

- [Terraform Best Practices](https://www.terraform-best-practices.com/)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [GitHub Repository Best Practices](https://docs.github.com/en/repositories)

---

## Congratulations!

You now have a professional, public infrastructure project that showcases your expertise!

**Next Steps**:
1. Keep it updated
2. Respond to issues/PRs
3. Add more features based on feedback
4. Use it in interviews to demonstrate your skills

---

**Questions?** Check [PROJECT_STATUS.md](PROJECT_STATUS.md) for detailed progress tracking.
