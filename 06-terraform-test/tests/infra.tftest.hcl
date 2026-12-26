# run => 1-n
# provider => 0-n
# variables => 0-1

# Terraform Roda testes na sequência em que foram declarados

variables {
  aws_region     = "us-east-2" # Ohio
  bucket_name    = "balde-aleatorio-0990987878876"
  table_name     = "usuarios"
  read_capacity  = 5
  write_capacity = 5
}

provider "aws" {
  region = var.aws_region
}

# unit test
run "validate_inputs" {

  # tfstate in-memory glabal -> pois não tem o bloco 'module' configure
  command = plan

  variables {
    aws_region     = "usa-east-2 # Invalid region (3-letter prefix)"
    bucket_name    = "Invalid Bucket Name! "
    table_name     = "ab ed er @!'"
    read_capacity  = 0
    write_capacity = -5
  }

  expect_failures = [
    var.aws_region,
    var.bucket_name,
    var.table_name,
    var.read_capacity,
    var.write_capacity
  ]
}

run "setup" {

  # tfstate in-memory individual -> pois 'module' foi declarado
  # não interfere no tfstate global.
  module {
    source = "./tests/setup"
  }
}

# sem a declaração 'command'
# integration test
run "create_tables" {
  variables {
    bucket_name    = run.setup.bucket_name
    table_name     = run.setup.table_name
    read_capacity  = run.setup.read_capacity
    write_capacity = run.setup.write_capacity
  }

  assert {
    condition     = aws_dynamodb_table.users.name == run.setup.table_name
    error_message = "Invalid table name."
  }

  assert {
    condition     = aws_dynamodb_table.users.read_capacity == run.setup.read_capacity
    error_message = "Invalid read capacity."
  }

  assert {
    condition     = aws_dynamodb_table.users.write_capacity == run.setup.write_capacity
    error_message = "Invalid write capacity."
  }
}

run "create_buckets" {
  variables {
    bucket_name    = run.setup.bucket_name
    table_name     = run.setup.table_name
    read_capacity  = run.setup.read_capacity
    write_capacity = run.setup.write_capacity
  }

  assert {
    condition     = aws_s3_bucket.s3_bucket.id == run.setup.bucket_name
    error_message = "Invalid S3 Bucket name"
  }

  assert {
    condition     = aws_s3_object.index.etag == filemd5("www/index.html")
    error_message = "Invalid eTag for index.html"
  }

  assert {
    condition     = aws_s3_object.error.etag == filemd5("www/error.html")
    error_message = "Invalid eTag for error.html"
  }
}

run "website_is_running" {
  command = plan

  module {
    source = "./tests/http"
  }

  variables {
    endpoint = run.create_buckets.website_endpoint
  }

  assert {
    condition     = data.http.index.status_code == 200
    error_message = "Website responded with HTTP status ${data.http.index.status_code}"
  }
}
