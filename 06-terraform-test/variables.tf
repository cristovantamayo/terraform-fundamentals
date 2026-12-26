variable "aws_region" {
  description = "AWS region to deploy the infrastructure"
  type        = string
  default     = "us-east-2"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "Invalid AWS region name."
  }
}

variable "aws_profile" {
  description = "Optional AWS CLI profile name"
  type        = string
  default     = null
}

variable "bucket_name" {
  description = "Globally unique name for the S3 bucket"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "Invalid S3 bucket name. Must be 3-63 characters, lowercase alphanumeric, dots or dashes, starting and ending with a letter or number."
  }
}

variable "table_name" {
  description = "Name of the DynamoDB table"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.-]{3,255}$", var.table_name))
    error_message = "Invalid DynamoDB table name. Must be 3-255 characters containing only alphanumeric characters, dots (.), dashes (-), and underscores (_)."
  }
}

variable "read_capacity" {
  description = "DynamoDB read capacity units"
  type        = number
  default     = 3

  validation {
    condition     = var.read_capacity > 0 && floor(var.read_capacity) == var.read_capacity
    error_message = "Invalid read capacity. Must be a positive integer greater than zero."
  }
}

  variable "write_capacity" {
    description = "DynamoDB write capacity units"
    type        = number
    default     = 3

    validation {
    condition     = var.write_capacity > 0 && floor(var.write_capacity) == var.write_capacity
    error_message = "Invalid write capacity. Must be a positive integer greater than zero."
  }
}
