variable "aws_profile" {
  type        = string
  description = ""
  default     = "tf014-admin"
}

variable "aws_region" {
  description = "AWS region where the resources will be created"

  type = object({
    dev  = string
    prod = string
  })

  default = {
    dev  = "eu-east-1"
    prod = "us-east-2"
  }
}

variable "instance" {
  description = "Instance configuration per workspace"

  type = object({
    dev = object({
      ami    = string
      type   = string
      number = number
    })
    prod = object({
      ami    = string
      type   = string
      number = number
    })
  })

  default = {
    dev = {
      ami    = "ami-00f520ee0512d18fc"
      type   = "t3.micro"
      number = 1
    }
    prod = {
      ami    = "ami-01e4a7224fcbfe81f"
      type   = "t3.medium"
      number = 2
    }
  }
}