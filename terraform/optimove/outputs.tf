output "name_servers" {
  description = "Enter these at GoDaddy (Nameservers → I'll use my own)."
  value       = aws_route53_zone.optimove.name_servers
}

output "site" {
  value = {
    site_url                   = module.optimove.site_url
    cloudfront_domain          = module.optimove.cloudfront_domain
    cloudfront_distribution_id = module.optimove.cloudfront_distribution_id
    prod_bucket                = module.optimove.prod_bucket
    preview_url                = module.optimove.preview_url
    preview_function_name      = module.optimove.preview_function_name
    region                     = module.optimove.region
    github_deploy_role_arn     = module.optimove.github_deploy_role_arn
    storyblok_webhook_url      = module.optimove.storyblok_webhook_url
  }
}
