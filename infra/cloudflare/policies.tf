resource "cloudflare_zero_trust_access_policy" "email" {
  account_id = var.account_id
  name       = "Email include"
  decision   = "allow"

  include = [
    for email in var.access_emails : {
      email = {
        email = email
      }
    }
  ]

  connection_rules = {
    rdp = {}
  }
}

resource "cloudflare_zero_trust_access_policy" "kas_keluarga" {
  account_id = var.account_id
  name       = "Kas Keluarga"
  decision   = "allow"

  include = [
    for email in var.kas_keluarga_emails : {
      email = {
        email = email
      }
    }
  ]

  require = local.google_app != null ? [
    { login_method = { id = one(cloudflare_zero_trust_access_identity_provider.google[*].id) } }
  ] : local.manage_login_methods ? [] : null

  lifecycle {
    precondition {
      condition     = !local.manage_login_methods || contains(values(local.login_methods), "onetimepin")
      error_message = "Keep One-time PIN configured for the other applications and for rollback."
    }
  }

  connection_rules = {
    rdp = {}
  }
}

resource "cloudflare_zero_trust_access_policy" "nine_router" {
  account_id = var.account_id
  name       = "9router"
  decision   = "allow"

  include = [
    for email in var.nine_router_emails : {
      email = {
        email = email
      }
    }
  ]

  connection_rules = {
    rdp = {}
  }
}

resource "cloudflare_zero_trust_access_policy" "bypass" {
  account_id = var.account_id
  name       = "Bypass All"
  decision   = "bypass"
  include    = [{ everyone = {} }]

  connection_rules = {
    rdp = {}
  }
}

resource "cloudflare_zero_trust_access_policy" "penpot" {
  account_id = var.account_id
  name       = "Penpot"
  decision   = "non_identity"

  include = [
    { service_token = { token_id = cloudflare_zero_trust_access_service_token.penpot.id } },
    { linked_app_token = { app_uid = cloudflare_zero_trust_access_application.this["penpot"].id } },
    { linked_app_token = { app_uid = cloudflare_zero_trust_access_application.this["penpot-mcp"].id } },
  ]

  connection_rules = {
    rdp = {}
  }
}

resource "cloudflare_zero_trust_access_policy" "opencode_mobile" {
  account_id = var.account_id
  name       = "OpenCode Mobile"
  decision   = "non_identity"

  include = [
    { service_token = { token_id = cloudflare_zero_trust_access_service_token.opencode-mobile.id } },
  ]

  connection_rules = {
    rdp = {}
  }
}
