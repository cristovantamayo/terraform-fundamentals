output "api_base_url" {
  description = "URL base do stage no API Gateway"
  value       = aws_api_gateway_stage.this.invoke_url
}

output "api_todos_url" {
  description = "Endpoint completo da API de Todos (/v1/todos)"
  value       = "${aws_api_gateway_stage.this.invoke_url}/v1/todos"
}

output "cognito_user_pool_id" {
  description = "ID do Cognito User Pool"
  value       = aws_cognito_user_pool.this.id
}

output "cognito_client_id" {
  description = "ID do App Client do Cognito"
  value       = aws_cognito_user_pool_client.this.id
}

output "cognito_login_url" {
  description = "URL da Hosted UI do Cognito para obter o id_token (OAuth implicit)"
  value       = "https://${aws_cognito_user_pool_domain.this.domain}.auth.${data.aws_region.current.region}.amazoncognito.com/login?client_id=${aws_cognito_user_pool_client.this.id}&response_type=token&scope=openid&redirect_uri=${urlencode(tolist(aws_cognito_user_pool_client.this.callback_urls)[0])}"
}

output "s3_bucket_name" {
  description = "Nome do bucket S3 para upload do todo.json"
  value       = aws_s3_bucket.todo.id
}

output "dynamodb_table_name" {
  description = "Nome da tabela DynamoDB"
  value       = aws_dynamodb_table.this.name
}

output "sns_topic_arn" {
  description = "ARN do tópico SNS"
  value       = aws_sns_topic.this.arn
}

output "lambda_s3_name" {
  description = "Nome da função Lambda acionada pelo S3"
  value       = aws_lambda_function.s3.function_name
}

output "lambda_dynamo_name" {
  description = "Nome da função Lambda de CRUD no DynamoDB"
  value       = aws_lambda_function.dynamo.function_name
}
