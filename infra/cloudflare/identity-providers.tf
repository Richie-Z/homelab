module "login_methods" {
  source     = "./modules/access-login-methods"
  count      = local.manage_login_methods ? 1 : 0
  account_id = var.account_id
}

locals {
  manage_login_methods = var.kas_keluarga_google_mode != "off"
  google_app           = var.kas_keluarga_google_mode == "enabled" ? "kas-keluarga" : null
  has_google_id        = trimspace(var.google_client_id) != ""
  has_google_secret    = nonsensitive(trimspace(var.google_client_secret) != "")
  login_methods        = local.manage_login_methods ? module.login_methods[0].types_by_id : {}
  non_google_idps = local.manage_login_methods ? toset([
    for id, type in local.login_methods : id if type != "google"
  ]) : null
}

resource "cloudflare_zero_trust_access_identity_provider" "google" {
  count      = local.manage_login_methods && (local.google_app != null || local.has_google_id || local.has_google_secret) ? 1 : 0
  account_id = var.account_id
  name       = "Google"
  type       = "google"

  config = {
    client_id     = trimspace(var.google_client_id)
    client_secret = trimspace(var.google_client_secret)
    pkce_enabled  = true
  }

  lifecycle {
    prevent_destroy = true

    precondition {
      condition     = local.has_google_id && local.has_google_secret
      error_message = "Supply both Google OAuth credentials before creating or enabling Google login."
    }

    precondition {
      condition     = local.google_app == null || contains(values(local.login_methods), "google")
      error_message = "Create and test the Google provider in prepare mode before enabling it."
    }
  }
}
