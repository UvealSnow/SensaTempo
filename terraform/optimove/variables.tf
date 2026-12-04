variable "aws_profile" {
  type        = string
  default     = null
  description = "AWS CLI profile for the account that hosts optimove.pro; null uses the default credentials."
}

variable "assume_role_arn" {
  type        = string
  default     = null
  description = "Role to assume in the hosting account (e.g. one the account owner creates for us); null uses the credentials as they are."
}

variable "create_github_oidc_provider" {
  type        = bool
  default     = false
  description = "true in an account without GitHub's OIDC provider; false reuses the existing one (Kevin's account)."
}

variable "activate_project_cost_tag" {
  type        = bool
  default     = false
  description = "true in a new account, so the budget can filter on the \"project\" tag; Kevin's account activates it in terraform/main.tf."
}

variable "github_repository" {
  type        = string
  default     = "UvealSnow/SensaTempo"
  description = "owner/repo allowed to assume the deploy role via GitHub OIDC."
}

variable "lambda_web_adapter_layer_version" {
  type        = number
  default     = 30
  description = "Version of the public LambdaAdapterLayerArm64 layer (30 = Lambda Web Adapter 1.1.0; published in mx-central-1)."
}

variable "domain_live" {
  type        = bool
  default     = false
  description = "Set to true once optimove.pro's nameservers point at the Route 53 zone: puts the domain on CloudFront (waits for the certificate)."
}

variable "zoho_dkim" {
  type = object({
    selector = string
    value    = string
  })
  default     = null
  description = "Zoho's DKIM TXT record for optimove.pro (a public key); null until generated in Zoho."
}
