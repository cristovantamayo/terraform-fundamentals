terraform {
  required_version = "1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.69.0"
    }
  }

  backend "s3" {
    bucket  = "tfstate-xxxxxxxxxxxx"
    key     = "dev/03-data-sources-s3/terraform.tfstate"
    region  = "us-east-2"
    profile = "tf014-admin"
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}
