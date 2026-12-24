locals {
  subnet_ids = { for k, v in aws_subnet.this : v.tags.Name => v.id }

  common_tags = {
    Project   = "Terraform"
    CreatedAt = "2026-12-23"
    ManagedBy = "Terraform"
    Owner     = "Cristovan Tamayo"
    Service   = "Auto Scaling App"
  }
}
