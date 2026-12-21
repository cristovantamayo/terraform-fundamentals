variable "environment" {
  type        = string
  description = "Deployment environment name"
  default     = "dev"
}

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

variable "domain" {
  type        = string
  description = ""
  default     = ""
}