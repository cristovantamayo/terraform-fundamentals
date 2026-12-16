variable "environment" {}

variable "aws_region" {
  type        = string
  description = "AWS region"
  default     = "us-east-2"
}

variable "aws_profile" {
  type        = string
  description = "AWS CLI profile name"
  default     = "tf014-admin"
}

variable "instance_ami" {
  type        = string
  description = "AMI ID for the EC2 instances"
  default     = "ami-01e4a7224fcbfe81f"

  validation {
    condition     = length(var.instance_ami) > 4 && substr(var.instance_ami, 0, 4) == "ami-"
    error_message = "The instance_ami value must be a valid AMI ID, starting with \"ami-\"."
  }
}

variable "instance_number" {
  type = object({
    dev  = number
    prod = number
  })

  description = "Number of instances to create per environment"

  default = {
    dev  = 1
    prod = 3
  }
}

variable "instance_type" {
  type = object({
    dev  = string
    prod = string
  })

  description = "EC2 instance type per environment"

  default = {
    dev  = "t3.micro"
    prod = "t3.medium"
  }
}

variable "instance_tags" {
  type        = map(string)
  description = "Additional tags for EC2 instances"
  default = {
    Name    = "ubuntu"
    Project = "Ctrl Shift Believe"
  }
}
