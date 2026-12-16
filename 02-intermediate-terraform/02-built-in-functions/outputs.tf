output "instance_public_ips" {
  description = "Public IP addresses of the provisioned EC2 instances"
  value       = aws_instance.server[*].public_ip
}

output "instance_names" {
  description = "Comma-separated Name tags of the provisioned EC2 instances"
  value       = join(", ", aws_instance.server[*].tags["Name"])
}
