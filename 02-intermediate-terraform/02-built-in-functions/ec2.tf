resource "aws_instance" "server" {
  count = local.instance_number <= 0 ? 0 : local.instance_number

  ami           = var.instance_ami
  instance_type = lookup(var.instance_type, var.environment, "t3.micro")

  tags = merge(
    local.common_tags,
    {
      Project = "AWS Course with Terraform"
      Env     = format("%s", var.environment)
      Name    = format("Instance %d", count.index + 1)
    }
  )
}
