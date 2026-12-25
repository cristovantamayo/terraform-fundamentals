# mock_provider "aws" {}
#
# variables {
#   aws_region     = "us-east-2"
#   bucket_name    = "tf-test-static-site-bucket"
#   table_name     = "tf-test-users-table"
#   read_capacity  = 5
#   write_capacity = 5
# }
#
# run "valid_plan" {
#   command = plan
#
#   assert {
#     condition     = aws_s3_bucket.s3_bucket.bucket == "tf-test-static-site-bucket"
#     error_message = "S3 bucket name did not match expected variable."
#   }
#
#   assert {
#     condition     = aws_s3_bucket_ownership_controls.s3_bucket.rule[0].object_ownership == "BucketOwnerEnforced"
#     error_message = "S3 bucket must enforce BucketOwnerEnforced (ACLs disabled)."
#   }
#
#   assert {
#     condition     = aws_s3_bucket_website_configuration.s3_bucket.index_document[0].suffix == "index.html"
#     error_message = "Website index document must be index.html."
#   }
#
#   assert {
#     condition     = aws_dynamodb_table.users.name == "tf-test-users-table"
#     error_message = "DynamoDB table name did not match expected variable."
#   }
#
#   assert {
#     condition     = aws_dynamodb_table.users.billing_mode == "PROVISIONED" && aws_dynamodb_table.users.read_capacity == 5 && aws_dynamodb_table.users.write_capacity == 5
#     error_message = "DynamoDB provisioned capacity did not match expected values."
#   }
#
#   assert {
#     condition     = aws_dynamodb_table.users.server_side_encryption[0].enabled == true && aws_dynamodb_table.users.point_in_time_recovery[0].enabled == true
#     error_message = "DynamoDB must have SSE and PITR enabled."
#   }
# }
#
# run "reject_invalid_region" {
#   command = plan
#
#   variables {
#     aws_region = "invalid_region"
#   }
#
#   expect_failures = [
#     var.aws_region,
#   ]
# }
#
# run "reject_invalid_bucket_name" {
#   command = plan
#
#   variables {
#     bucket_name = "-Invalid_Bucket-"
#   }
#
#   expect_failures = [
#     var.bucket_name,
#   ]
# }
#
# run "reject_invalid_table_name" {
#   command = plan
#
#   variables {
#     table_name = "ab"
#   }
#
#   expect_failures = [
#     var.table_name,
#   ]
# }
#
# run "reject_invalid_capacities" {
#   command = plan
#
#   variables {
#     read_capacity  = 0
#     write_capacity = -1
#   }
#
#   expect_failures = [
#     var.read_capacity,
#     var.write_capacity,
#   ]
# }
