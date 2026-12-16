locals {

  ips_filepath = "ips.json"

  common_tags = {
    Name        = "My bucket"
    Environment = "Dev"
    ManagedBy   = "Terraform"
    Owner       = "Cristovan Tamayo"
  }
}