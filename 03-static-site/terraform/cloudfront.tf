# resource "aws_cloudfront_origin_access_identity" "this" {
#   comment = local.domain
# }
#
# resource "aws_acm_certificate" "cert" {
#   count    = local.has_domain ? 1 : 0
#   provider = aws.us_east_1
#
#   domain_name       = local.domain
#   validation_method = "DNS"
#
#   tags = {
#     Environment = var.environment
#   }
#
#   lifecycle {
#     create_before_destroy = true
#   }
# }
#
# resource "aws_cloudfront_distribution" "this" {
#   count = local.has_domain ? 1 : 0
#
#   enabled             = true
#   is_ipv6_enabled     = true
#   comment             = "Managed by Terraform"
#   default_root_object = "index.html"
#   aliases             = local.has_domain ? [local.domain] : []
#
#   logging_config {
#     bucket          = module.logs.domain_name
#     prefix          = "cdn/"
#     include_cookies = true
#   }
#
#   default_cache_behavior {
#     allowed_methods        = ["HEAD", "GET", "OPTIONS"]
#     cached_methods         = ["HEAD", "GET"]
#     target_origin_id       = local.regional_domain
#     viewer_protocol_policy = "redirect-to-https"
#     min_ttl                = 0
#     default_ttl            = 3600  # 1h
#     max_ttl                = 86400 # 1d
#
#     forwarded_values {
#       query_string = false
#       headers      = ["Origin"]
#       cookies {
#         forward = "none"
#       }
#     }
#   }
#
#   origin {
#     domain_name = local.regional_domain
#     origin_id   = local.regional_domain
#
#     s3_origin_config {
#       origin_access_identity = aws_cloudfront_origin_access_identity.this.cloudfront_access_identity_path
#     }
#   }
#
#   restrictions {
#     geo_restriction {
#       restriction_type = "none"
#     }
#   }
#
#   dynamic "viewer_certificate" {
#     for_each = local.has_domain ? [] : [0]
#     content {
#       cloudfront_default_certificate = true
#     }
#   }
#
#   dynamic "viewer_certificate" {
#     for_each = local.has_domain ? [0] : []
#     content {
#       acm_certificate_arn = aws_acm_certificate_validation.cert[0].certificate_arn
#       ssl_support_method  = "sni-only"
#     }
#   }
#
#   tags = local.common_tags
# }
