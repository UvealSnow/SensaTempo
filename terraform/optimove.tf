# --- optimove.pro (theme "optimove") ---
# The domain stays registered at GoDaddy; its DNS moves to this zone.
# Mail stays on Zoho: the records below copy the GoDaddy zone (export of 2026-12-04).

resource "aws_route53_zone" "optimove" {
  name    = "optimove.pro"
  comment = "Optimove; mail on Zoho"
}

resource "aws_route53_record" "optimove_mx" {
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "optimove.pro"
  type    = "MX"
  ttl     = 3600
  records = ["10 mx.zoho.com", "20 mx2.zoho.com", "50 mx3.zoho.com"]
}

# SPF and Zoho's domain verification share the apex TXT set
resource "aws_route53_record" "optimove_txt" {
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "optimove.pro"
  type    = "TXT"
  ttl     = 3600
  records = [
    "v=spf1 include:zoho.com ~all",
    "zoho-verification=zb15714193.zmverify.zoho.com",
  ]
}

# Report-only; no rua until there's a mailbox to read the reports
resource "aws_route53_record" "optimove_dmarc" {
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "_dmarc.optimove.pro"
  type    = "TXT"
  ttl     = 3600
  records = ["v=DMARC1; p=none"]
}

# Zoho Mail Admin → Domains → optimove.pro → Email Authentication → DKIM
resource "aws_route53_record" "optimove_zoho_dkim" {
  count   = var.optimove_zoho_dkim == null ? 0 : 1
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "${var.optimove_zoho_dkim.selector}._domainkey.optimove.pro"
  type    = "TXT"
  ttl     = 3600
  records = [join("\"\"", regexall(".{1,255}", var.optimove_zoho_dkim.value))]
}

# Runs in Frankfurt; the certificate (CloudFront's) stays in us-east-1
module "optimove" {
  source = "./modules/site"
  providers = {
    aws           = aws.frankfurt
    aws.us_east_1 = aws
  }

  name              = "optimove"
  display_name      = "Optimove"
  metric_namespace  = "Optimove"
  github_repository = var.github_repository
  contact_allowed_origins = [
    "https://optimove.pro",
    "https://preview.optimove.pro",
  ]

  domain        = "optimove.pro"
  zone_id       = aws_route53_zone.optimove.zone_id
  attach_domain = var.optimove_domain_live
  ses_domain    = true

  lambda_web_adapter_layer_version = var.lambda_web_adapter_layer_version
  origin_access_control_id         = aws_cloudfront_origin_access_control.default.id
  github_oidc_provider_arn         = aws_iam_openid_connect_provider.github.arn
  alerts_topic_arn                 = aws_sns_topic.alerts_frankfurt.arn
}
