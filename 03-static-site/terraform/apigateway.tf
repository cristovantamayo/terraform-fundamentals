# API Gateway HTTP API (v2) - menor custo possível (sem custo fixo, apenas por requisição)
# Faz proxy HTTPS para o S3 Static Website Hosting sem precisar de CloudFront, VPC ou ALB.
resource "aws_apigatewayv2_api" "website" {
  name          = "${local.domain}-http-api"
  protocol_type = "HTTP"
  tags          = local.common_tags
}

resource "aws_apigatewayv2_integration" "website_root" {
  api_id             = aws_apigatewayv2_api.website.id
  integration_type   = "HTTP_PROXY"
  integration_method = "ANY"
  connection_type    = "INTERNET"
  integration_uri    = "http://${module.website.website}/"
}

resource "aws_apigatewayv2_integration" "website_proxy" {
  api_id             = aws_apigatewayv2_api.website.id
  integration_type   = "HTTP_PROXY"
  integration_method = "ANY"
  connection_type    = "INTERNET"
  integration_uri    = "http://${module.website.website}/{proxy}"
}

resource "aws_apigatewayv2_route" "website_root" {
  api_id    = aws_apigatewayv2_api.website.id
  route_key = "ANY /"
  target    = "integrations/${aws_apigatewayv2_integration.website_root.id}"
}

resource "aws_apigatewayv2_route" "website_proxy" {
  api_id    = aws_apigatewayv2_api.website.id
  route_key = "ANY /{proxy+}"
  target    = "integrations/${aws_apigatewayv2_integration.website_proxy.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.website.id
  name        = "$default"
  auto_deploy = true
  tags        = local.common_tags
}

# Domínio customizado HTTPS usando o certificado ACM regional (acm.tf)
resource "aws_apigatewayv2_domain_name" "website" {
  count = local.has_domain ? 1 : 0

  domain_name = local.domain

  domain_name_configuration {
    certificate_arn = aws_acm_certificate_validation.regional[0].certificate_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }

  tags = local.common_tags
}

resource "aws_apigatewayv2_api_mapping" "website" {
  count = local.has_domain ? 1 : 0

  api_id      = aws_apigatewayv2_api.website.id
  domain_name = aws_apigatewayv2_domain_name.website[0].id
  stage       = aws_apigatewayv2_stage.default.id
}

# Aponta o domínio raiz no Route 53 para o domínio customizado do API Gateway
resource "aws_route53_record" "apigateway_website" {
  count = local.has_domain ? 1 : 0

  name    = local.domain
  type    = "A"
  zone_id = data.aws_route53_zone.this[0].zone_id

  alias {
    evaluate_target_health = false
    name                   = aws_apigatewayv2_domain_name.website[0].domain_name_configuration[0].target_domain_name
    zone_id                = aws_apigatewayv2_domain_name.website[0].domain_name_configuration[0].hosted_zone_id
  }
}

output "apigateway-url" {
  value = aws_apigatewayv2_api.website.api_endpoint
}

output "website-https-url" {
  value = local.has_domain ? "https://${local.domain}" : aws_apigatewayv2_api.website.api_endpoint
}
