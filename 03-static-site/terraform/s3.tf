data "template_file" "s3-public-policy" {
  template = file("policy.json")
  vars = {
    bucket_name = local.domain
    # cdn_oai     = aws_cloudfront_origin_access_identity.this.id
  }
}

module "logs" {
  source        = "github.com/chgasparoto/terraform-s3-object-notification"
  name          = "${local.domain}-logs"
  acl           = "log-delivery-write"
  force_destroy = !local.has_domain
  tags          = local.common_tags
}

module "website" {
  source = "github.com/chgasparoto/terraform-s3-object-notification"
  name   = local.domain
  acl    = "public-read"
  policy = {
    json = data.template_file.s3-public-policy.rendered
  }
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
  force_destroy           = !local.has_domain
  tags                    = local.common_tags

  versioning = {
    status = "Enabled"
  }

  filepath = "${local.website_filepath}/build"
  website = {
    index_document = "index.html"
    error_document = "index.html"
  }

  logging = {
    target_bucket = module.logs.name
    target_prefix = "access/"
  }
}

module "redirect" {
  source                  = "github.com/chgasparoto/terraform-s3-object-notification"
  name                    = "www.${local.domain}"
  acl                     = "public-read"
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
  force_destroy           = !local.has_domain
  tags                    = local.common_tags

  website = {
    redirect_all_requests_to = local.has_domain ? var.domain : module.website.website
  }
}





