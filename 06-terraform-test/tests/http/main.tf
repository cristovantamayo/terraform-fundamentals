terraform {
  required_version = "1.17.2"

  required_providers {
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
  }
}

variable "endpoint" {
  type = string
}

data "http" "index" {
  url = var.endpoint
  method = "GET"
}