# Contributing to Terraform AWS Foundation

First off, thank you for considering contributing to Terraform AWS Foundation! It's people like you that make this project a great resource for the community.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [How Can I Contribute?](#how-can-i-contribute)
- [Development Setup](#development-setup)
- [Pull Request Process](#pull-request-process)
- [Coding Standards](#coding-standards)
- [Documentation](#documentation)

---

## Code of Conduct

This project and everyone participating in it is governed by our commitment to creating a welcoming and inclusive environment. Please be respectful and constructive in all interactions.

---

## How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check existing issues. When creating a bug report, include:

- **Clear title and description**
- **Terraform version** (`terraform --version`)
- **AWS provider version**
- **Steps to reproduce**
- **Expected vs actual behavior**
- **Relevant logs or error messages**
- **Configuration files** (sanitized of secrets!)

### Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion, include:

- **Clear use case** - What problem does this solve?
- **Proposed solution** - How should it work?
- **Alternatives considered** - What other approaches did you think about?
- **Additional context** - Screenshots, examples, etc.

### Contributing Code

We welcome contributions! Here are some areas where help is especially appreciated:

**New Features**:
- Additional application templates (Python, Go, Java, etc.)
- Multi-region support
- EKS/Kubernetes alternative
- Service mesh integration
- Advanced monitoring dashboards

**Documentation**:
- Tutorials and guides
- Architecture diagrams
- Troubleshooting scenarios
- Cost optimization tips
- Security best practices

**Testing**:
- Terratest examples
- Validation scripts
- Pre-commit hooks
- CI/CD improvements

**Bug Fixes**:
- Fix issues in the issue tracker
- Improve error handling
- Update deprecated resources

---

## Development Setup

### Prerequisites

```bash
# Install Terraform
brew install terraform

# Install pre-commit (optional but recommended)
brew install pre-commit

# Install tflint for Terraform linting
brew install tflint

# Install terraform-docs for documentation
brew install terraform-docs
```

### Local Development

1. **Fork and Clone**
   ```bash
   git clone https://github.com/YOUR_USERNAME/terraform-aws-foundation.git
   cd terraform-aws-foundation
   ```

2. **Create a Branch**
   ```bash
   git checkout -b feature/your-feature-name
   # or
   git checkout -b fix/issue-123
   ```

3. **Make Your Changes**
   - Follow the coding standards below
   - Add/update tests if applicable
   - Update documentation

4. **Test Your Changes**
   ```bash
   # Validate Terraform syntax
   terraform fmt -recursive -check

   # Validate configuration
   cd terraform/your-module
   terraform init
   terraform validate

   # Run tflint
   tflint

   # Test in a real AWS environment (use a test account!)
   terraform plan
   terraform apply
   ```

5. **Commit Your Changes**
   ```bash
   git add .
   git commit -m "feat: add new application template for Python"
   ```

---

## Pull Request Process

### Before Submitting

- [ ] Code follows the style guidelines
- [ ] Self-review of code completed
- [ ] Comments added for complex logic
- [ ] Documentation updated (README, module docs, etc.)
- [ ] No new warnings generated
- [ ] Terraform validate passes
- [ ] Tested in AWS environment (if possible)

### Commit Message Format

Use conventional commits:

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Types**:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation only
- `style`: Formatting changes
- `refactor`: Code restructuring
- `test`: Adding tests
- `chore`: Maintenance tasks

**Examples**:
```
feat(ecs): add support for Fargate Spot instances

Add variables to enable Fargate Spot capacity providers
for cost optimization. Includes documentation and examples.

Closes #123
```

```
fix(rds): correct subnet group configuration

Multi-AZ deployments were failing due to incorrect subnet
group configuration. This fix ensures all database subnets
are included in the subnet group.

Fixes #456
```

### Pull Request Template

When opening a PR, please include:

```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Refactoring
- [ ] Other (please describe)

## Testing
How did you test this?

## Checklist
- [ ] Code follows style guidelines
- [ ] Self-reviewed
- [ ] Documentation updated
- [ ] Terraform validate passes
- [ ] Tested in AWS (if applicable)

## Screenshots (if applicable)

## Additional Notes
```

---

## Coding Standards

### Terraform Style

1. **Use `terraform fmt`**
   ```bash
   terraform fmt -recursive
   ```

2. **Naming Conventions**
   ```hcl
   # Use snake_case for resources, variables, outputs
   resource "aws_security_group" "app_server" {
     name = "app-server-sg"  # Use kebab-case for AWS resource names
   }

   variable "instance_type" {
     description = "EC2 instance type"
     type        = string
   }

   output "vpc_id" {
     description = "ID of the VPC"
     value       = aws_vpc.main.id
   }
   ```

3. **Variable Ordering**
   ```hcl
   variable "name" {
     description = "Clear, concise description"
     type        = string
     default     = null  # If optional

     validation {
       condition     = can(regex("^[a-z0-9-]+$", var.name))
       error_message = "Name must contain only lowercase letters, numbers, and hyphens."
     }
   }
   ```

4. **Resource Organization**
   - One resource type per file when possible
   - Related resources can be grouped
   - Use `locals.tf` for local values
   - Use `outputs.tf` for outputs
   - Use `variables.tf` for variables
   - Use `data.tf` for data sources

5. **Comments**
   ```hcl
   # Brief description of the resource
   resource "aws_instance" "app" {
     # Use inline comments for non-obvious settings
     instance_type = var.instance_type  # t3.medium for production

     # Block comments for complex logic
     # This security group allows...
     vpc_security_group_ids = [aws_security_group.app.id]
   }
   ```

6. **Module Structure**
   ```
   module-name/
   ├── README.md           # Module documentation
   ├── main.tf             # Primary resources
   ├── variables.tf        # Input variables
   ├── outputs.tf          # Output values
   ├── versions.tf         # Terraform and provider versions
   ├── data.tf             # Data sources (optional)
   ├── locals.tf           # Local values (optional)
   └── examples/           # Usage examples
       └── basic/
           ├── main.tf
           └── README.md
   ```

### Documentation Standards

1. **Module README Template**
   ```markdown
   # Module Name

   Brief description

   ## Usage

   ```hcl
   module "example" {
     source = "../../modules/module-name"

     name = "example"
     # ...
   }
   ```

   ## Requirements

   | Name | Version |
   |------|---------|
   | terraform | >= 1.0 |
   | aws | >= 4.0 |

   ## Inputs

   | Name | Description | Type | Default | Required |
   |------|-------------|------|---------|:--------:|
   | name | Resource name | `string` | n/a | yes |

   ## Outputs

   | Name | Description |
   |------|-------------|
   | id | Resource ID |

   ## Examples

   See `examples/` directory
   ```

2. **Inline Documentation**
   - Every variable needs a description
   - Every output needs a description
   - Complex resources need explanatory comments
   - Uncommon configurations need justification

3. **Use terraform-docs**
   ```bash
   terraform-docs markdown table . > README.md
   ```

---

## Testing

### Manual Testing

1. **Create a test environment**
   ```bash
   export TF_VAR_environment=test
   export AWS_PROFILE=test-account
   ```

2. **Test deployment**
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

3. **Verify functionality**
   - Check AWS Console
   - Test endpoints
   - Review logs

4. **Clean up**
   ```bash
   terraform destroy
   ```

### Automated Testing (Future)

We plan to add Terratest examples:

```go
func TestTerraformAwsVpc(t *testing.T) {
    terraformOptions := &terraform.Options{
        TerraformDir: "../examples/basic",
    }

    defer terraform.Destroy(t, terraformOptions)
    terraform.InitAndApply(t, terraformOptions)

    vpcId := terraform.Output(t, terraformOptions, "vpc_id")
    assert.NotEmpty(t, vpcId)
}
```

---

## Documentation

### What to Document

- **README**: Overview, quick start, features
- **Module docs**: All inputs, outputs, examples
- **Architecture docs**: Design decisions, diagrams
- **Runbooks**: Operational procedures
- **Troubleshooting**: Common issues and solutions

### Documentation Tools

- **Markdown**: All documentation in Markdown
- **terraform-docs**: Auto-generate module documentation
- **Diagrams**: Use draw.io, Lucidchart, or CloudCraft
- **Code comments**: Explain the "why", not the "what"

---

## Release Process

(For maintainers)

1. Update CHANGELOG.md
2. Update version in relevant files
3. Create GitHub release with notes
4. Tag release: `git tag v1.0.0`
5. Push tags: `git push --tags`

---

## Questions?

- **GitHub Issues**: For bugs and feature requests
- **GitHub Discussions**: For questions and ideas
- **Email**: For security issues (see SECURITY.md)

---

Thank you for contributing!
