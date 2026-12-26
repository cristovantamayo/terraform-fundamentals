output "s3_bucket_name" {
  description = "Name of the S3 website bucket"
  value       = aws_s3_bucket.s3_bucket.bucket
}

output "website_endpoint" {
  description = "Website endpoint URL"
  value       = "http://${aws_s3_bucket_website_configuration.s3_bucket.website_endpoint}/index.html"
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB users table"
  value       = aws_dynamodb_table.users.name
}

output "aws_region" {
  description = "AWS Region"
  value       = var.aws_region
}
