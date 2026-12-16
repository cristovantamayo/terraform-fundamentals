resource "terraform_data" "remote_state_test" {
  input = {
    environment = var.environment
    owner       = "Cristovan Tamayo"
    managed_by  = "Terraform"
  }
}

output "remote_state_test" {
  description = "Sample value stored in the remote S3 state without provisioning billable AWS resources"
  value       = terraform_data.remote_state_test.output
}
