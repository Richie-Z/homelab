locals {
  google_app             = var.kas_keluarga_google_enabled ? "kas-keluarga" : null
  has_google_credentials = trimspace(var.google_client_id) != "" && nonsensitive(trimspace(var.google_client_secret) != "")
  non_google_idps = var.kas_keluarga_google_enabled ? toset([
    for provider in data.cloudflare_zero_trust_access_identity_providers.account[0].result :
    provider.id if provider.type != "google"
  ]) : null
}

data "cloudflare_zero_trust_access_identity_providers" "account" {
  count      = var.kas_keluarga_google_enabled ? 1 : 0
  account_id = var.account_id
}

resource "cloudflare_zero_trust_access_identity_provider" "google" {
  count      = var.kas_keluarga_google_enabled ? 1 : 0
  account_id = var.account_id
  name       = "Google"
  type       = "google"

  config = {
    client_id     = trimspace(var.google_client_id)
    client_secret = trimspace(var.google_client_secret)
    pkce_enabled  = true
  }

  lifecycle {
    precondition {
      condition     = local.has_google_credentials && length(local.non_google_idps) > 0
      error_message = "Set both Google credentials and keep a non-Google login method configured for the other apps."
    }
  }
}
