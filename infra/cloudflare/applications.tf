resource "cloudflare_zero_trust_access_application" "this" {
  for_each = local.access_apps

  account_id           = var.account_id
  name                 = each.value.name
  domain               = each.value.destinations[0]
  type                 = "self_hosted"
  app_launcher_visible = true
  session_duration     = contains(local.google_login_apps, each.key) ? try(each.value.session_duration, "24h") : "24h"
  allowed_idps         = contains(local.google_login_apps, each.key) ? cloudflare_zero_trust_access_identity_provider.google[*].id : local.non_google_idps

  http_only_cookie_attribute = false
  auto_redirect_to_identity  = contains(local.google_login_apps, each.key)
  enable_binding_cookie      = false
  options_preflight_bypass   = false

  destinations = [
    for uri in each.value.destinations : {
      type = "public"
      uri  = uri
    }
  ]

  policies = [
    for index, policy in concat([each.value.policy], try(each.value.additional_policies, [])) : {
      id         = local.access_policy_ids[policy]
      precedence = index + 1
    }
  ]
}
