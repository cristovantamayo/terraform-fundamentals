terraform {
  required_version = "1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }

  backend "s3" {
    bucket       = "tfstate-632404568073"
    key          = "dev/01-using-remote-state/terraform.tfstate"
    region       = "us-east-2"
    profile      = "tf014-admin"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}