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

variable "aws_account_id" {
  type        = string
  description = ""
  default     = ""
}

variable "service_name" {
  type        = string
  description = ""
  default     = "autoscaling-app"
}

variable "instance_type" {
  type        = string
  description = ""
  default     = "t3.micro"
}

variable "instance_key_name" {
  type        = string
  description = "Existing EC2 Key Pair name in the target region (null to launch without SSH key pair)"
  default     = "cristovan_kp"
}

variable "allowed_ssh_cidr" {
  type        = string
  description = "CIDR block allowed to connect via SSH (prefer <YOUR_IP>/32 or use SSM Session Manager)"
  default     = "0.0.0.0/0"
}
