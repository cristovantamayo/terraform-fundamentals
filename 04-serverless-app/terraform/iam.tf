data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# Trust policy compartilhada para execution roles das funções Lambda
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    sid     = "AllowLambdaAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# --------------- S3 Lambda Role --------------------

data "aws_iam_policy_document" "s3" {
  statement {
    sid     = "AllowReadS3Objects"
    effect  = "Allow"
    actions = ["s3:GetObject"]

    # TODO: Restringir para ["${aws_s3_bucket.<bucket>.arn}/*"] quando s3.tf for criado
    resources = ["arn:aws:s3:::*/*"]
  }

  statement {
    sid     = "AllowPublishSNS"
    effect  = "Allow"
    actions = ["sns:Publish"]

    # TODO: Restringir para [aws_sns_topic.<topic>.arn] quando sns.tf for criado
    resources = [
      "arn:aws:sns:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*"
    ]
  }
}

resource "aws_iam_role" "s3" {
  name               = "${var.service_domain}-s3-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
  tags               = local.common_tags
}

resource "aws_iam_policy" "s3" {
  name   = "${var.service_domain}-s3-lambda-execute-policy"
  policy = data.aws_iam_policy_document.s3.json
  tags   = local.common_tags
}

resource "aws_iam_role_policy_attachment" "s3_execute" {
  role       = aws_iam_role.s3.name
  policy_arn = aws_iam_policy.s3.arn
}

resource "aws_iam_role_policy_attachment" "s3_basic_logs" {
  role       = aws_iam_role.s3.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# --------------- DynamoDB Lambda Role --------------------

data "aws_iam_policy_document" "dynamo" {
  statement {
    sid    = "AllowDynamoDBCrud"
    effect = "Allow"

    actions = [
      "dynamodb:DeleteItem",
      "dynamodb:PutItem",
      "dynamodb:Scan",
      "dynamodb:UpdateItem",
    ]

    resources = [aws_dynamodb_table.this.arn]
  }
}

resource "aws_iam_role" "dynamo" {
  name               = "${var.service_domain}-dynamo-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
  tags               = local.common_tags
}

resource "aws_iam_policy" "dynamo" {
  name   = "${var.service_domain}-dynamo-lambda-execute-policy"
  policy = data.aws_iam_policy_document.dynamo.json
  tags   = local.common_tags
}

resource "aws_iam_role_policy_attachment" "dynamo" {
  role       = aws_iam_role.dynamo.name
  policy_arn = aws_iam_policy.dynamo.arn
}

resource "aws_iam_role_policy_attachment" "dynamo_basic_logs" {
  role       = aws_iam_role.dynamo.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
