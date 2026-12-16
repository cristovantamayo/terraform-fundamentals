resource "aws_s3_bucket" "this" {
  bucket = "${random_pet.bucket.id}-${var.environment}"
  tags   = local.common_tags
}

resource "aws_s3_object" "this" {
  bucket       = aws_s3_bucket.this.bucket
  key          = "config/${local.ips_filepath}"
  source       = local.ips_filepath
  etag         = filemd5(local.ips_filepath)
  content_type = "application/json"
}


resource "aws_s3_object" "random" {
  bucket       = aws_s3_bucket.this.bucket
  key          = "config/${random_pet.bucket.id}.json"
  source       = local.ips_filepath
  etag         = filemd5(local.ips_filepath)
  content_type = "application/json"

  tags = local.common_tags
}