terraform {
  required_version = "1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.69.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}



resource "terraform_data" "validation" {

  triggers_replace = {
    timestamp = timestamp()
  }

  provisioner "local-exec" {
    command = "echo Hello World"
  }
}