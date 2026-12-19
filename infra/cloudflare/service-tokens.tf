resource "cloudflare_zero_trust_access_service_token" "penpot" {
  account_id = var.account_id
  name       = "opencode-penpot"
  duration   = "forever"
  enabled    = true
}

resource "cloudflare_zero_trust_access_service_token" "opencode-mobile" {
  account_id = var.account_id
  name       = "opencode-mobile"
  duration   = "forever"
  enabled    = true
}
