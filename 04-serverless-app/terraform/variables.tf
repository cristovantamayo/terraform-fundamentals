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

variable "aws_account_id" {
  type        = number
  description = ""
  default     = 632404568073
}

variable "service_name" {
  type        = string
  description = ""
  default     = "Todos"
}

variable "service_domain" {
  type        = string
  description = ""
  default     = "api-todos"
}

variable "function_name" {
  type        = string
  description = ""
  default     = "lambda-assume-role"
}