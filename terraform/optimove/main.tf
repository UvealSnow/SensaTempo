# optimove.pro: its own Terraform root (own state, own account-wide pieces) so it can move to
# another AWS account by changing backend.hcl and the credentials, without touching the other sites.
# Runs in Mexico (mx-central-1); CloudFront's certificate stays in us-east-1.

terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }

  # Bucket and key come from backend.hcl (`pnpm tf:optimove:init`)
  backend "s3" {}
}

locals {
  tags = { project = "optimove" }
}

provider "aws" {
  region  = "us-east-1"
  profile = var.aws_profile

  dynamic "assume_role" {
    for_each = var.assume_role_arn == null ? [] : [var.assume_role_arn]
    content {
      role_arn = assume_role.value
    }
  }

  default_tags {
    tags = local.tags
  }
}

provider "aws" {
  alias   = "mexico"
  region  = "mx-central-1"
  profile = var.aws_profile

  dynamic "assume_role" {
    for_each = var.assume_role_arn == null ? [] : [var.assume_role_arn]
    content {
      role_arn = assume_role.value
    }
  }

  default_tags {
    tags = local.tags
  }
}

# --- Account-wide pieces (one set per AWS account) ---

resource "aws_cloudfront_origin_access_control" "default" {
  name                              = "optimove-s3-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# An account has one GitHub OIDC provider; Kevin's account already has it (terraform/main.tf)
resource "aws_iam_openid_connect_provider" "github" {
  count          = var.create_github_oidc_provider ? 1 : 0
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 0 : 1
  url   = "https://token.actions.githubusercontent.com"
}

locals {
  github_oidc_provider_arn = var.create_github_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

data "aws_ssm_parameter" "alerts_email" {
  provider = aws.mexico
  name     = "/optimove/alerts/email"
}

# Alarms can only notify a topic in their own region
resource "aws_sns_topic" "alerts" {
  provider = aws.mexico
  name     = "optimove-alerts"
}

resource "aws_sns_topic_subscription" "alerts_email" {
  provider  = aws.mexico
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = data.aws_ssm_parameter.alerts_email.value
}

# The "project" tag has to be active for the filter to work; in Kevin's account terraform/main.tf
# activates it, in a new account set activate_project_cost_tag = true
resource "aws_ce_cost_allocation_tag" "project" {
  count   = var.activate_project_cost_tag ? 1 : 0
  tag_key = "project"
  status  = "Active"
}

resource "aws_budgets_budget" "optimove" {
  name         = "optimove-monthly"
  budget_type  = "COST"
  limit_amount = "5"
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_filter {
    name   = "TagKeyValue"
    values = ["user:project$optimove"]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [data.aws_ssm_parameter.alerts_email.value]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [data.aws_ssm_parameter.alerts_email.value]
  }
}

# --- DNS: the domain stays at GoDaddy; its zone moves here. Mail stays on Zoho (export of 2026-12-04) ---

resource "aws_route53_zone" "optimove" {
  name    = "optimove.pro"
  comment = "Optimove; mail on Zoho"
}

resource "aws_route53_record" "mx" {
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "optimove.pro"
  type    = "MX"
  ttl     = 3600
  records = ["10 mx.zoho.com", "20 mx2.zoho.com", "50 mx3.zoho.com"]
}

# SPF and Zoho's domain verification share the apex TXT set
resource "aws_route53_record" "txt" {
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
resource "aws_route53_record" "dmarc" {
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "_dmarc.optimove.pro"
  type    = "TXT"
  ttl     = 3600
  records = ["v=DMARC1; p=none"]
}

# Zoho Mail Admin → Domains → optimove.pro → Email Authentication → DKIM
resource "aws_route53_record" "zoho_dkim" {
  count   = var.zoho_dkim == null ? 0 : 1
  zone_id = aws_route53_zone.optimove.zone_id
  name    = "${var.zoho_dkim.selector}._domainkey.optimove.pro"
  type    = "TXT"
  ttl     = 3600
  records = [join("\"\"", regexall(".{1,255}", var.zoho_dkim.value))]
}

# --- Site ---

module "optimove" {
  source = "../modules/site"
  providers = {
    aws           = aws.mexico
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
  attach_domain = var.domain_live
  ses_domain    = true

  lambda_web_adapter_layer_version = var.lambda_web_adapter_layer_version
  origin_access_control_id         = aws_cloudfront_origin_access_control.default.id
  github_oidc_provider_arn         = local.github_oidc_provider_arn
  alerts_topic_arn                 = aws_sns_topic.alerts.arn
}
