# Terraform Fundamentals on AWS

A hands-on Infrastructure as Code (IaC) repository documenting a structured progression through **Terraform** on **Amazon Web Services (AWS)** — from provisioning a first S3 bucket to managing variables, locals, outputs, resource imports, IAM role assumption, and encrypted remote state backends.

---

## Table of Contents

- [Overview](#overview)
- [Tech Stack & Providers](#tech-stack--providers)
- [Repository Structure](#repository-structure)
- [Module Breakdown](#module-breakdown)
  - [01 — Terraform Basics](#01--terraform-basics)
  - [02 — Intermediate Terraform](#02--intermediate-terraform)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
  - [Standard Workflow](#standard-workflow)
  - [Working with Remote State](#working-with-remote-state)
  - [Importing Existing Resources](#importing-existing-resources)
- [Best Practices & Notes](#best-practices--notes)
- [Author](#author)

---

## Overview

This repository serves as both a **practical study lab** and a **reusable reference** for building, modifying, importing, and managing cloud infrastructure declaratively using Terraform. Each directory is a self-contained Terraform configuration focused on a specific core concept, designed to be executed and explored independently.

### Key Concepts Covered

- **Core Terraform Workflow:** `init`, `plan`, `apply`, `destroy`, and saving execution plans (`-out`).
- **Provider & Version Pinning:** Explicit Terraform CLI and provider version constraints.
- **Parameterization:** Typed input variables (`string`, `map(string)`), defaults, and reusable values.
- **AWS Authentication Patterns:** Named AWS CLI profiles and IAM `assume_role` delegation.
- **Expressions & State Introspection:** Local values, string interpolation, outputs, built-in functions (`filemd5`), and data sources (`aws_caller_identity`).
- **Brownfield Adoption:** Importing pre-existing console-created AWS resources using Terraform's declarative `import` block and configuration generation.
- **Remote State Management:** Bootstrapping a versioned S3 state bucket and configuring partial S3 backends with external `backend.hcl` files, server-side encryption, and native S3 state locking (`use_lockfile = true`).

---

## Tech Stack & Providers

| Tool / Provider | Version | Purpose |
| :--- | :--- | :--- |
| [Terraform](https://developer.hashicorp.com/terraform) | `1.17.2` | Infrastructure as Code CLI |
| [`hashicorp/aws`](https://registry.terraform.io/providers/hashicorp/aws/latest) | `6.69.0` / `6.75.0` | AWS resource provisioning (S3, EC2, IAM) |
| [`hashicorp/random`](https://registry.terraform.io/providers/hashicorp/random/latest) | `3.9.1` | Generating unique resource identifiers (`random_pet`) |

---

## Repository Structure

```text
terraform-fundamentals/
├── 01-terraform-basics/
│   ├── 01-first-script/
│   │   └── main.tf                     # First S3 bucket with provider & version pinning
│   ├── 02-altering-destroying/
│   │   └── main.tf                     # Updating resources, execution plans, and teardown
│   ├── 03-variables/
│   │   ├── main.tf                     # EC2 instance with AWS provider assume_role
│   │   └── variables.tf                # Input variable definitions (strings & maps)
│   └── 04-locals-outputs-interpolation/
│       ├── main.tf                     # Multi-provider setup (aws + random)
│       ├── variables.tf                # Environment, AWS, and instance variables
│       ├── locals.tf                   # Shared tags and local file path constants
│       ├── random.tf                   # random_pet generator for unique bucket names
│       ├── s3.tf                       # S3 bucket and JSON object uploads with filemd5()
│       ├── s3b.tf                      # Generated config for an imported S3 bucket
│       ├── import-buckets.tf           # Declarative import block example
│       ├── outputs.tf                  # Bucket name, ARN, domain name, and object path
│       └── ips.json                    # Sample JSON payload uploaded to S3
│
└── 02-intermediate-terraform/
    └── 01-remote-state/
        ├── 00-remote-state-bucket/
        │   ├── main.tf                 # Versioned S3 bucket named via aws_caller_identity
        │   └── variables.tf            # Region, profile, and environment variables
        └── 01-using-remote-state/
            ├── main.tf                 # Partial S3 backend block (backend "s3" {})
            ├── backend.hcl             # External backend configuration (bucket, key, encrypt, use_lockfile)
            ├── state_test.tf           # Zero-cost terraform_data resource tracked in remote S3 state
            └── variables.tf            # Input variable definitions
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
| **[`00-remote-state-bucket`](./02-intermediate-terraform/01-remote-state/00-remote-state-bucket)** | `aws_s3_bucket`, `aws_s3_bucket_versioning`, `aws_caller_identity` | Bootstrapping a dedicated remote state S3 bucket dynamically named with the AWS Account ID and enabling object versioning for state recovery. |
| **[`01-using-remote-state`](./02-intermediate-terraform/01-remote-state/01-using-remote-state)** | `terraform_data` (S3 backend) | Partial backend configuration (`backend "s3" {}`), externalizing backend settings in `backend.hcl` with `encrypt = true` and native S3 locking (`use_lockfile = true`), and storing Terraform state remotely in S3 with zero AWS compute cost. |

---

## Prerequisites

Before running any module, make sure you have:

1. **Terraform CLI** installed (`v1.17.2`, or adjust `required_version` in `main.tf` to match your installed version).
2. **AWS CLI** configured with valid credentials and named profiles (the examples reference profiles such as `tf014` and `tf014-admin` in `us-east-2`).
3. **IAM permissions** appropriate for creating and destroying S3 buckets, S3 objects, EC2 instances, and assuming roles where configured.

> **Note:** Remember to update environment-specific defaults before applying — such as `aws_profile`, `aws_region`, `aws_role_arn`, `instance_ami`, and globally unique S3 bucket names in `variables.tf`, `main.tf`, or `backend.hcl`.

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

The remote state module is executed in two stages:

1. **Bootstrap the S3 state bucket:**
   ```bash
   cd 02-intermediate-terraform/01-remote-state/00-remote-state-bucket
   terraform init
   terraform apply
   ```

2. **Initialize and apply using the external `backend.hcl` configuration:**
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

---

## Best Practices & Notes

- **Never commit sensitive state or plan files:** `.gitignore` is configured to ignore `*.tfstate`, `*.tfstate.*`, `*.tfplan`, `tfplan.out`, and `.terraform/`.
- **Clean up after lab sessions:** Always run `terraform destroy` on modules that provision billable resources (such as EC2 instances) once you finish experimenting.
- **Avoid hardcoding account-specific values in shared repos:** Prefer passing values via `*.tfvars` files, environment variables (`TF_VAR_*`), or external `-backend-config` files.

---

## Author

**Cristovan Tamayo**
