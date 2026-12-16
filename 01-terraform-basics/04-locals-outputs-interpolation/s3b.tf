# __generated__ by Terraform
# Please review these resources and move them into your main configuration files.

# __generated__ by Terraform from "amzn-bucket-created-from-console"
resource "aws_s3_bucket" "import_bucket" {
  bucket              = "amzn-bucket-created-from-console"
  bucket_namespace    = "global"
  force_destroy       = false
  object_lock_enabled = false
  region              = "us-east-2"
  tags                = {}
  tags_all            = {}
}
