variable "aws_region" {
  type        = string
  description = ""
  default     = "us-east-2"
}

variable "aws_profile" {
  type        = string
  description = ""
  default     = "tf014-admin"
}

variable "instance_type" {
  type        = string
  description = ""
  default     = "t3.micro"
}
