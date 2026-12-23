resource "aws_sns_topic" "this" {
  name = "${var.service_domain}-sns-topic"
  tags = local.common_tags
}

resource "aws_sns_topic_subscription" "dynamo" {
  topic_arn = aws_sns_topic.this.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.dynamo.arn

  depends_on = [aws_lambda_permission.sns]
}
