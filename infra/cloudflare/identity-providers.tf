locals {
  has_google_credentials = trimspace(var.google_client_id) != "" && nonsensitive(trimspace(var.google_client_secret) != "")
}

resource "cloudflare_zero_trust_access_identity_provider" "google" {
  count      = var.google_login_enabled ? 1 : 0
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
      condition     = local.has_google_credentials
      error_message = "Set both google_client_id and google_client_secret when enabling Google login."
    }
  }
}
