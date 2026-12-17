resource "random_pet" "this" {
  length = 5
}

resource "aws_s3_bucket" "this" {
  bucket = "my-bucket-${random_pet.this.id}"
}

resource "aws_s3_object" "this" {
  bucket       = aws_s3_bucket.this.bucket
  key          = "instances/${local.instance.ami}.json"
  content      = jsonencode(local.instance)
  etag         = md5(jsonencode(local.instance))
  content_type = "application/json"
}
