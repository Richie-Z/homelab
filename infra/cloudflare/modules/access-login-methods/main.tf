terraform {
  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
    }
  }
}

variable "account_id" {
  type = string
}

data "cloudflare_zero_trust_access_identity_providers" "account" {
  account_id = var.account_id
}

output "types_by_id" {
  value = {
    for provider in data.cloudflare_zero_trust_access_identity_providers.account.result :
    provider.id => provider.type
  }
}
