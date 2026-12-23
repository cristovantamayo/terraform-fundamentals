locals {
  lambdas_path = "${path.module}/../app/lambdas"
  layers_path  = "${path.module}/../app/layers/nodejs"
  layer_name   = "joi.zip"

  common_tags = {
    Project   = "TODO Serverless App"
    CreatedAt = "2026-12-21"
    ManagedBy = "Terraform"
    Owner     = "Cristovan Tamayo"
    Service   = var.service_name
  }
}
