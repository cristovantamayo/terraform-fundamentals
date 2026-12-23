terraform {
  required_version = "1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }

    archive = {
      source  = "hashicorp/archive"
      version = "2.8.1"
    }

    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
  }

  backend "s3" {}
}

provider "aws" {
  region  = var.aws_region["prod"]
  profile = var.aws_profile
}