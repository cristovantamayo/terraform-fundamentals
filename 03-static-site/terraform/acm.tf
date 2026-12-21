# Certificado ACM regional (mesma região do API Gateway: var.aws_region)
resource "aws_acm_certificate" "regional" {
  count = local.has_domain ? 1 : 0

  domain_name       = local.domain
  validation_method = "DNS"

  tags = merge(local.common_tags, {
    Environment = var.environment
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "regional_cert_validation" {
  for_each = local.has_domain ? {
    for dvo in aws_acm_certificate.regional[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = data.aws_route53_zone.this[0].zone_id
}

resource "aws_acm_certificate_validation" "regional" {
  count = local.has_domain ? 1 : 0

  certificate_arn         = aws_acm_certificate.regional[0].arn
  validation_record_fqdns = [for record in aws_route53_record.regional_cert_validation : record.fqdn]
}
