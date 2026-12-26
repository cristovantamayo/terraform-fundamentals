# https://developer.hashicorp.com/terraform/language/tests
# https://developer.hashicorp.com/terraform/cli/commands/test

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project   = "Terraform Fundamentals"
      Module    = "Terraform Test"
      CreatedAt = "2026-12-24"
      ManagedBy = "Terraform"
      Owner     = "Cristovan Tamayo"
    }
  }
}
