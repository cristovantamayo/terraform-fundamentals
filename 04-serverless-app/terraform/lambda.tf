resource "terraform_data" "build_lambda_layers" {
  triggers_replace = {
    layer_build = filemd5("${local.layers_path}/package.json")
  }

  provisioner "local-exec" {
    working_dir = local.layers_path
    command     = "npm install --omit=dev && cd .. && rm -f ${local.layer_name} && zip -9 -r --quiet ${local.layer_name} nodejs"
  }
}

resource "aws_lambda_layer_version" "joi" {
  layer_name               = "joi-layer"
  description              = "Joi schema validation library"
  filename                 = "${local.layers_path}/../${local.layer_name}"
  compatible_runtimes      = ["nodejs26.x"]
  compatible_architectures = ["x86_64", "arm64"]

  lifecycle {
    replace_triggered_by = [terraform_data.build_lambda_layers]
  }

  depends_on = [terraform_data.build_lambda_layers]
}

# --------------- S3 Lambda --------------------

data "archive_file" "s3" {
  type        = "zip"
  source_file = "${local.lambdas_path}/s3/index.js"
  output_path = "${path.module}/files/s3-artefact.zip"
}

resource "aws_cloudwatch_log_group" "s3" {
  name              = "/aws/lambda/s3"
  retention_in_days = 14
  tags              = local.common_tags
}

resource "aws_lambda_function" "s3" {
  function_name = "s3"
  handler       = "index.handler"
  role          = aws_iam_role.s3.arn
  runtime       = "nodejs26.x"
  architectures = ["arm64"]

  filename         = data.archive_file.s3.output_path
  source_code_hash = data.archive_file.s3.output_base64sha256

  timeout     = 30
  memory_size = 128

  layers = [aws_lambda_layer_version.joi.arn]

  environment {
    variables = {
      TOPIC_ARN = aws_sns_topic.this.arn
    }
  }

  depends_on = [aws_cloudwatch_log_group.s3]

  tags = local.common_tags
}

resource "aws_lambda_permission" "s3" {
  statement_id   = "AllowExecutionFromS3Bucket"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.s3.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.todo.arn
  source_account = data.aws_caller_identity.current.account_id
}

# --------------- DynamoDB Lambda --------------------

data "archive_file" "dynamo" {
  type        = "zip"
  source_file = "${local.lambdas_path}/dynamo/index.js"
  output_path = "${path.module}/files/dynamo-artefact.zip"
}

resource "aws_cloudwatch_log_group" "dynamo" {
  name              = "/aws/lambda/dynamo"
  retention_in_days = 14
  tags              = local.common_tags
}

resource "aws_lambda_function" "dynamo" {
  function_name = "dynamo"
  handler       = "index.handler"
  role          = aws_iam_role.dynamo.arn
  runtime       = "nodejs26.x"
  architectures = ["arm64"]

  filename         = data.archive_file.dynamo.output_path
  source_code_hash = data.archive_file.dynamo.output_base64sha256

  timeout     = 30
  memory_size = 128

  environment {
    variables = {
      TABLE = aws_dynamodb_table.this.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.dynamo]

  tags = local.common_tags
}

resource "aws_lambda_permission" "dynamo" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dynamo.function_name
  principal     = "apigateway.amazonaws.com"
  # TODO: Restringir para "${aws_api_gateway_rest_api.<api>.execution_arn}/*/*" quando api_gateway.tf for criado
  source_arn = "arn:aws:execute-api:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*/*"
}

resource "aws_lambda_permission" "sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dynamo.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.this.arn
}
