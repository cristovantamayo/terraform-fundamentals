output "name" {
  description = "Name of the S3 bucket."
  value       = aws_s3_bucket.this.bucket
}

output "arn" {
  description = "ARN of the S3 bucket."
  value       = aws_s3_bucket.this.arn
}

output "website" {
  description = "Website endpoint (if static website hosting is configured)."
  value       = try(aws_s3_bucket_website_configuration.this[0].website_endpoint, null)
}

output "regional_domain_name" {
  description = "Bucket region-specific domain name."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "domain_name" {
  description = "Global bucket domain name."
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "website_domain" {
  description = "Domain of the website endpoint (if static website hosting is configured)."
  value       = try(aws_s3_bucket_website_configuration.this[0].website_domain, null)
}

output "hosted_zone_id" {
  description = "Route 53 Hosted Zone ID for this bucket's region."
  value       = aws_s3_bucket.this.hosted_zone_id
}

output "files" {
  description = "List of uploaded object filenames."
  value       = keys(module.objects)
}
