terraform {
  required_version = "1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.69.0"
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

locals {
  env = terraform.workspace == "default" ? "dev" : terraform.workspace
}

resource "aws_instance" "web" {
  count = lookup(var.instance, local.env)["number"]

  associate_public_ip_address = false

  ami           = lookup(var.instance, local.env)["ami"]
  instance_type = lookup(var.instance, local.env)["type"]

  tags = {
    Name = "Minha máquina web ${local.env}"
    Env  = local.env
  }
}