data "aws_route53_zone" "this" {
  count = local.has_domain ? 1 : 0

  name = "${local.domain}."
}

# Recursos originais acoplados ao CloudFront (substituídos por acm.tf e apigateway.tf)
# resource "aws_route53_record" "cert_validation" {
#   for_each = local.has_domain ? {
#     for dvo in aws_acm_certificate.cert[0].domain_validation_options : dvo.domain_name => {
#       name   = dvo.resource_record_name
#       record = dvo.resource_record_value
#       type   = dvo.resource_record_type
#     }
#   } : {}
#
#   allow_overwrite = true
#   name            = each.value.name
#   records         = [each.value.record]
#   ttl             = 60
#   type            = each.value.type
#   zone_id         = data.aws_route53_zone.this[0].zone_id
# }
#
# resource "aws_acm_certificate_validation" "cert" {
#   count    = local.has_domain ? 1 : 0
#   provider = aws.us_east_1
#
#   certificate_arn         = aws_acm_certificate.cert[0].arn
#   validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
# }
#
# resource "aws_route53_record" "website" {
#   count = local.has_domain ? 1 : 0
#
#   name = local.domain
#
#   type = "A"
#
#   zone_id = data.aws_route53_zone.this[0].zone_id
#
#   alias {
#     evaluate_target_health = false
#     name                   = aws_cloudfront_distribution.this[0].domain_name
#     zone_id                = aws_cloudfront_distribution.this[0].hosted_zone_id
#   }
# }

resource "aws_route53_record" "www" {
  count = local.has_domain ? 1 : 0

  name = "www.${local.domain}"

  type = "A"

  zone_id = data.aws_route53_zone.this[0].zone_id

  alias {
    evaluate_target_health = false
    name                   = module.redirect.website_domain
    zone_id                = module.redirect.hosted_zone_id
  }
}
