# Terraform Fundamentals on AWS

A complete hands-on Infrastructure as Code (IaC) repository documenting a full end-to-end progression through **Terraform** on **Amazon Web Services (AWS)** — from provisioning a first S3 bucket to building reusable modules, production-style architectures (static website, event-driven serverless API, multi-AZ autoscaling web stack), and automated infrastructure testing with `terraform test`.

---

## Table of Contents

- [Overview](#overview)
- [Tech Stack & Providers](#tech-stack--providers)
- [Repository Structure](#repository-structure)
- [Module Breakdown](#module-breakdown)
  - [01 — Terraform Basics](#01--terraform-basics)
  - [02 — Intermediate Terraform](#02--intermediate-terraform)
  - [03 — Static Website](#03--static-website)
  - [04 — Serverless Application](#04--serverless-application)
  - [05 — Autoscaling Application](#05--autoscaling-application)
  - [06 — Terraform Testing](#06--terraform-testing)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
  - [Standard Workflow](#standard-workflow)
  - [Working with Remote State](#working-with-remote-state)
  - [Importing Existing Resources](#importing-existing-resources)
  - [Deploying the Static Website](#deploying-the-static-website)
  - [Running Automated Tests](#running-automated-tests)
- [Best Practices & Notes](#best-practices--notes)
- [Author](#author)

---

## Overview

This repository serves as both a **completed hands-on study lab** and a **reusable IaC reference** for designing, provisioning, importing, and testing AWS infrastructure declaratively with Terraform. Each directory is a self-contained configuration focused on a specific concept or real-world architecture, designed to be explored and executed independently.

### Key Concepts Covered

- **Core Terraform Workflow:** `init`, `fmt`, `validate`, `plan`, `apply`, `destroy`, and binary execution plans (`-out`).
- **Provider & Version Pinning:** Explicit Terraform CLI and provider version constraints, including multi-provider setups.
- **Parameterization & Expressions:** Typed input variables, `locals`, string interpolation, outputs, built-in functions (`lookup`, `filemd5`), templates, and zip archiving.
- **AWS Authentication Patterns:** Named AWS CLI profiles and IAM `assume_role` delegation.
- **Brownfield Adoption:** Importing pre-existing AWS resources using Terraform's declarative `import` block and configuration generation.
- **Remote State & Workspaces:** Bootstrapping a versioned S3 state bucket, partial S3 backends (`backend.hcl`) with encryption and native S3 locking (`use_lockfile = true`), cross-stack `terraform_remote_state` reads, and multi-environment workspaces.
- **Iteration, Modules & Lifecycle:** `count`, `for_each`, `for` expressions, splat (`[*]`), nested local/remote modules, `terraform_data`, and `local-exec` provisioners.
- **Real-World AWS Architectures:**
  - **Static Website:** React SPA deployed to S3 with Route 53, ACM TLS certificates, HTTP API Gateway v2, and an automated build/deploy script.
  - **Serverless Application:** Event-driven Todo API built with API Gateway REST, Amazon Cognito, AWS Lambda (with custom Node.js Layers), DynamoDB, S3 event notifications, SNS, CloudWatch Logs, and least-privilege IAM.
  - **Autoscaling Application:** Multi-AZ custom VPC with public/private subnets, Application Load Balancer, EC2 Launch Templates, Auto Scaling Group with CPU target-tracking and CloudWatch alarms, RDS MySQL, Jenkins server, and granular VPC security group rules.
- **Automated Infrastructure Testing:** Native `terraform test` suites (`*.tftest.hcl`) covering input validation, resource assertions, setup/HTTP helper modules, and mocked unit plans.

---

## Tech Stack & Providers

| Tool / Provider | Version | Purpose |
| :--- | :--- | :--- |
| [Terraform](https://developer.hashicorp.com/terraform) | `1.17.2` | Infrastructure as Code CLI & native test runner |
| [`hashicorp/aws`](https://registry.terraform.io/providers/hashicorp/aws/latest) | `6.69.0` / `6.75.0` | AWS resource provisioning (S3, EC2, VPC, ALB, ASG, RDS, Lambda, API Gateway, Cognito, DynamoDB, SNS, Route 53, ACM, IAM, CloudWatch) |
| [`hashicorp/random`](https://registry.terraform.io/providers/hashicorp/random/latest) | `3.9.1` / `~> 3.7` | Generating unique resource names and randomized test parameters (`random_pet`, `random_integer`) |
| [`hashicorp/archive`](https://registry.terraform.io/providers/hashicorp/archive/latest) | `2.8.1` | Packaging Lambda source code and rendered templates into ZIP archives |
| [`hashicorp/http`](https://registry.terraform.io/providers/hashicorp/http/latest) | `~> 3.4` | Verifying live HTTP endpoints during `terraform test` integration runs |
| [Node.js / npm](https://nodejs.org/) | LTS | Building the React SPA (`03-static-site`) and Lambda functions/layers (`04-serverless-app`) |

---

## Repository Structure

```text
terraform-fundamentals/
├── 01-terraform-basics/
│   ├── 01-first-script/                # First S3 bucket with provider & version pinning
│   ├── 02-altering-destroying/         # Updating resources, saved plans, and teardown
│   ├── 03-variables/                   # EC2 instance with variables & IAM assume_role
│   └── 04-locals-outputs-interpolation/# Multi-file layout, locals, outputs, random_pet, import blocks
│
├── 02-intermediate-terraform/
│   ├── 01-remote-state/
│   │   ├── 00-remote-state-bucket/     # Versioned S3 state bucket named via aws_caller_identity
│   │   └── 01-using-remote-state/      # Partial S3 backend (backend.hcl) with native S3 locking
│   ├── 02-built-in-functions/          # lookup(), template_file, archive_file, EC2 + S3 upload
│   ├── 03-data-source/
│   │   ├── ec2/                        # Dynamic Ubuntu AMI lookup with data.aws_ami
│   │   └── s3/                         # Cross-stack outputs via data.terraform_remote_state
│   ├── 04-foreach-for-splat/           # count, for_each, for expressions, and splat [*]
│   ├── 05-modules/                     # Nested local modules (s3_module -> s3_object) for S3 website
│   ├── 06-workspaces/                  # Environment-aware EC2 provisioning via terraform.workspace
│   └── 07-terraform_data-providers/    # terraform_data, triggers_replace, and local-exec provisioner
│
├── 03-static-site/
│   ├── script/deploy.sh                # Automated React build + Terraform fmt/init/validate/plan/apply
│   ├── terraform/                      # S3 modules, ACM cert, Route 53, HTTP API Gateway v2
│   └── website/                        # React SPA source code
│
├── 04-serverless-app/
│   ├── app/
│   │   ├── lambdas/{s3,dynamo}/        # Node.js Lambda handlers for S3 & DynamoDB workflows
│   │   └── layers/                     # Custom Joi validation Lambda Layer
│   ├── docs/                           # Reference guides (API Gateway & Lambda Terraform tutorials)
│   └── terraform/                      # API Gateway REST, Cognito, Lambda, DynamoDB, S3, SNS, IAM
│
├── 05-autoscaling-app/                 # Multi-AZ VPC, ALB, Launch Template, ASG, CloudWatch, RDS, Jenkins
│
└── 06-terraform-test/
    ├── tests/
    │   ├── infra.tftest.hcl            # End-to-end integration test suite (setup, assertions, HTTP check)
    │   ├── unit.tftest.hcl             # Mocked plan & variable validation unit test template
    │   ├── setup/                      # Helper module generating random test inputs
    │   └── http/                       # Helper module checking live S3 website availability
    └── www/                            # Static HTML assets (index.html, error.html)
```

---

## Module Breakdown

### 01 — Terraform Basics

| Module | AWS Resources | Concepts Practiced |
| :--- | :--- | :--- |
| **[`01-first-script`](./01-terraform-basics/01-first-script)** | `aws_s3_bucket` | Minimal HCL configuration, `required_version`, `required_providers`, named AWS profile, and resource tagging. |
| **[`02-altering-destroying`](./01-terraform-basics/02-altering-destroying)** | `aws_s3_bucket` | Detecting configuration drift, updating attributes/tags, exporting binary plans (`tfplan.out`), and cleanly destroying resources. |
| **[`03-variables`](./01-terraform-basics/03-variables)** | `aws_instance` | Separating configuration from values with `variables.tf`, typed variables (`string`, `map(string)`), and authenticating via IAM `assume_role`. |
| **[`04-locals-outputs-interpolation`](./01-terraform-basics/04-locals-outputs-interpolation)** | `aws_s3_bucket`, `aws_s3_object`, `random_pet` | Multi-file layout, `locals` for DRY tags/paths, string interpolation, `filemd5()` for object change tracking, `outputs`, and importing console-created S3 buckets via `import` blocks. |

### 02 — Intermediate Terraform

| Module | AWS Resources | Concepts Practiced |
| :--- | :--- | :--- |
| **[`01-remote-state/00-remote-state-bucket`](./02-intermediate-terraform/01-remote-state/00-remote-state-bucket)** | `aws_s3_bucket`, `aws_s3_bucket_versioning`, `aws_caller_identity` | Bootstrapping a dedicated remote state S3 bucket dynamically named with the AWS Account ID and enabling object versioning for state recovery. |
| **[`01-remote-state/01-using-remote-state`](./02-intermediate-terraform/01-remote-state/01-using-remote-state)** | `terraform_data` (S3 backend) | Partial backend configuration (`backend "s3" {}`), externalizing backend settings in `backend.hcl` with `encrypt = true` and native S3 locking (`use_lockfile = true`). |
| **[`02-built-in-functions`](./02-intermediate-terraform/02-built-in-functions)** | `aws_instance`, `aws_s3_bucket`, `aws_s3_object`, `random_pet` | Built-in functions (`lookup`), rendering JSON payloads with `template_file`, zipping artifacts with `archive_file`, and uploading generated archives to S3. |
| **[`03-data-source`](./02-intermediate-terraform/03-data-source)** | `aws_ami`, `aws_instance`, `aws_s3_bucket`, `aws_s3_object`, `terraform_remote_state` | Querying the latest Ubuntu AMI dynamically (`ec2/`) and sharing outputs across independent state files using `terraform_remote_state` (`s3/`). |
| **[`04-foreach-for-splat`](./02-intermediate-terraform/04-foreach-for-splat)** | `aws_instance`, `aws_iam_user`, `aws_ami` | Iterating over maps and sets with `for_each` and `count`, transforming collections with `for` list/map expressions, and extracting attributes with splat (`[*]`). |
| **[`05-modules`](./02-intermediate-terraform/05-modules)** | `aws_s3_bucket`, `aws_s3_bucket_*`, `aws_s3_object`, `random_pet` | Authoring reusable local modules (`s3_module`) with nested submodules (`s3_object`) to provision standard buckets and static S3 websites. |
| **[`06-workspaces`](./02-intermediate-terraform/06-workspaces)** | `aws_instance` (S3 backend) | Isolating environment state with Terraform workspaces (`terraform.workspace`) and mapping per-environment instance counts/types via `lookup()`. |
| **[`07-terraform_data-providers`](./02-intermediate-terraform/07-terraform_data-providers)** | `terraform_data` | Replacing `null_resource` with `terraform_data`, forcing re-execution with `triggers_replace`, and running local commands via `local-exec`. |

### 03 — Static Website

| Module | AWS Resources | Concepts Practiced |
| :--- | :--- | :--- |
| **[`03-static-site`](./03-static-site)** | `aws_acm_certificate`, `aws_route53_record`, `aws_apigatewayv2_*`, S3 (via remote GitHub module) | End-to-end static React SPA hosting with DNS-validated ACM TLS certificates, custom domain routing on HTTP API Gateway v2, external GitHub modules (`logs`, `website`, `redirect`), and an automated shell deployment pipeline ([`deploy.sh`](./03-static-site/script/deploy.sh)). |

### 04 — Serverless Application

| Module | AWS Resources | Concepts Practiced |
| :--- | :--- | :--- |
| **[`04-serverless-app`](./04-serverless-app)** | `aws_api_gateway_*`, `aws_cognito_user_pool*`, `aws_lambda_function`, `aws_lambda_layer_version`, `aws_dynamodb_table`, `aws_s3_bucket`, `aws_s3_bucket_notification`, `aws_sns_topic*`, `aws_iam_*`, `aws_cloudwatch_log_group` | Event-driven Serverless Todo application combining REST API Gateway with a Cognito authorizer, Lambda functions packaged via `archive_file`, automated Lambda Layer builds (`terraform_data` + Joi), S3-to-Lambda and SNS-to-Lambda triggers, DynamoDB storage, least-privilege IAM policy documents, architecture diagram ([`diagram.png`](./04-serverless-app/terraform/diagram.png)), and reference tutorials in [`docs/`](./04-serverless-app/docs). |

### 05 — Autoscaling Application

| Module | AWS Resources | Concepts Practiced |
| :--- | :--- | :--- |
| **[`05-autoscaling-app`](./05-autoscaling-app)** | `aws_vpc`, `aws_subnet`, `aws_internet_gateway`, `aws_route_table*`, `aws_security_group`, `aws_vpc_security_group_*_rule`, `aws_lb*`, `aws_launch_template`, `aws_autoscaling_group`, `aws_autoscaling_policy`, `aws_cloudwatch_metric_alarm`, `aws_db_instance`, `aws_instance` | Production-style multi-tier AWS network and compute stack: custom VPC across available AZs, public/private subnets, granular security group rules, Application Load Balancer, EC2 Launch Template with bootstrap script ([`ec2_setup.sh`](./05-autoscaling-app/ec2_setup.sh)), Auto Scaling Group with CPU target-tracking policy and CloudWatch alarm, RDS MySQL database, and a dedicated Jenkins instance. |

### 06 — Terraform Testing

| Module | AWS Resources | Concepts Practiced |
| :--- | :--- | :--- |
| **[`06-terraform-test`](./06-terraform-test)** | `aws_s3_bucket`, `aws_s3_bucket_*`, `aws_s3_object`, `aws_dynamodb_table` | Native Terraform testing framework (`terraform test`) with `*.tftest.hcl` files: input variable validation, dynamic setup module (`tests/setup`), real AWS resource creation & assertion checks (encryption, PITR, website config), live HTTP verification (`tests/http`), and mocked plan unit tests (`tests/unit.tftest.hcl`). |

---

## Prerequisites

Before running any module, make sure you have:

1. **Terraform CLI** installed (`v1.17.2`, or adjust `required_version` in `main.tf` / `versions.tf` to match your installed version).
2. **AWS CLI** configured with valid credentials and named profiles (examples reference profiles such as `tf014` and `tf014-admin` in `us-east-2`).
3. **IAM permissions** appropriate for the services used in the target module (S3, EC2, VPC, RDS, Lambda, API Gateway, Cognito, DynamoDB, SNS, Route 53, ACM, CloudWatch, and IAM).
4. **Node.js & npm** installed if running [`03-static-site`](./03-static-site) (React build) or [`04-serverless-app`](./04-serverless-app) (Lambda Layer build).

> **Note:** Update environment-specific defaults before applying — such as `aws_profile`, `aws_region`, `aws_role_arn`, domain names, and globally unique S3 bucket names in `variables.tf`, `main.tf`, or `backend.hcl`.

---

## Getting Started

### Standard Workflow

Navigate into any module directory and run the standard Terraform lifecycle commands:

```bash
cd 01-terraform-basics/01-first-script

# 1. Initialize providers and working directory
terraform init

# 2. Preview infrastructure changes and save an execution plan
terraform plan -out=tfplan.out

# 3. Apply the saved plan
terraform apply tfplan.out

# 4. Tear down resources when finished to avoid AWS charges
terraform destroy
```

### Working with Remote State

Modules using the S3 remote backend are initialized with an external `backend.hcl` file:

1. **Bootstrap the S3 state bucket (once):**
   ```bash
   cd 02-intermediate-terraform/01-remote-state/00-remote-state-bucket
   terraform init
   terraform apply
   ```

2. **Initialize and apply using `backend.hcl`:**
   Update `bucket`, `region`, and `profile` in `backend.hcl` to match your bootstrapped bucket, then run:
   ```bash
   cd ../01-using-remote-state
   terraform init -backend-config=backend.hcl
   terraform plan -out=tfplan.out
   terraform apply tfplan.out
   ```

### Importing Existing Resources

In [`04-locals-outputs-interpolation`](./01-terraform-basics/04-locals-outputs-interpolation), `import-buckets.tf` and `s3b.tf` illustrate how to adopt an existing AWS resource created outside Terraform using a declarative `import` block:

```bash
terraform plan -generate-config-out=generated.tf
```

Review the generated resource block, refine it as needed, and run `terraform apply` to bring the resource under Terraform state management.

### Deploying the Static Website

In [`03-static-site`](./03-static-site), the deployment script builds the React app and executes the full Terraform workflow:

```bash
./03-static-site/script/deploy.sh yourdomain.com
```

### Running Automated Tests

In [`06-terraform-test`](./06-terraform-test), run the native Terraform test suite (provisions ephemeral test resources, validates assertions and HTTP availability, and automatically destroys them afterward):

```bash
cd 06-terraform-test
terraform init -backend=false
terraform test
```

---

## Best Practices & Notes

- **Never commit sensitive state or plan files:** `.gitignore` is configured to ignore `*.tfstate`, `*.tfstate.*`, `*.tfplan`, `tfplan.out`, and `.terraform/`.
- **Clean up after lab sessions:** Always run `terraform destroy` on modules that provision billable resources (such as EC2 instances, ALB, NAT/VPC resources, and RDS instances) once you finish experimenting.
- **Avoid hardcoding account-specific values in shared repos:** Prefer passing values via `*.tfvars` files, environment variables (`TF_VAR_*`), or external `-backend-config` files.
- **Prefer native S3 locking (`use_lockfile = true`):** Modern Terraform versions support native S3 state locking without requiring a separate DynamoDB lock table.

---

## Author

**Cristovan Tamayo**
