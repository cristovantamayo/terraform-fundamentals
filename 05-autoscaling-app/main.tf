terraform {
  required_version = "1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }

  backend "s3" {} // Ancoragem remota
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
  allowed_account_ids = ["632404568073"]
}