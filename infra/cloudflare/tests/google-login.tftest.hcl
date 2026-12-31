mock_provider "cloudflare" {
  override_during = plan

  mock_resource "cloudflare_zero_trust_access_identity_provider" {
    defaults = { id = "google" }
  }
}

override_module {
  target          = module.login_methods
  override_during = plan
  outputs         = { types_by_id = { cloudflare = "cloudflare", existing = "github", google = "google" } }
}

variables {
  account_id           = "00000000000000000000000000000000"
  zone_id              = "11111111111111111111111111111111"
  cloudflare_api_token = "mock"
  access_emails        = []
  nine_router_emails   = []
  kas_keluarga_emails  = ["family"]
}

run "off_by_default" {
  command = plan

  assert {
    condition     = length(module.login_methods) == 0 && length(cloudflare_zero_trust_access_identity_provider.google) == 0
    error_message = "Off mode must not read or create identity providers."
  }

  assert {
    condition = alltrue([
      for app in cloudflare_zero_trust_access_application.this :
      app.allowed_idps == null && !app.auto_redirect_to_identity && app.session_duration == "24h"
    ])
    error_message = "Disabled setup must preserve the existing app settings."
  }
}

run "pin_existing_methods_before_creating_google" {
  command = plan
  variables {
    kas_keluarga_google_mode = "prepare"
  }

  override_module {
    target          = module.login_methods
    override_during = plan
    outputs         = { types_by_id = { cloudflare = "cloudflare", existing = "github" } }
  }

  assert {
    condition     = length(cloudflare_zero_trust_access_identity_provider.google) == 0
    error_message = "The first preparation step must not create a Google provider."
  }

  assert {
    condition = alltrue([
      for app in cloudflare_zero_trust_access_application.this :
      app.allowed_idps == toset(["cloudflare", "existing"]) && !app.auto_redirect_to_identity
    ])
    error_message = "Every managed app must keep its existing login methods during setup."
  }
}

run "test_provider_before_cutover" {
  command = plan
  variables {
    kas_keluarga_google_mode = "prepare"
    google_client_id         = "test.apps.googleusercontent.com"
    google_client_secret     = "mock"
  }

  assert {
    condition = (
      cloudflare_zero_trust_access_identity_provider.google[0].type == "google" &&
      cloudflare_zero_trust_access_identity_provider.google[0].config.pkce_enabled &&
      cloudflare_zero_trust_access_application.this["kas-keluarga"].allowed_idps == toset(["cloudflare", "existing"]) &&
      !cloudflare_zero_trust_access_application.this["kas-keluarga"].auto_redirect_to_identity &&
      cloudflare_zero_trust_access_application.this["kas-keluarga"].session_duration == "24h"
    )
    error_message = "Preparing Google must preserve the old login and support rollback."
  }
}

run "google_only_for_kas_keluarga" {
  command = plan
  variables {
    kas_keluarga_google_mode = "enabled"
    google_client_id         = "test.apps.googleusercontent.com"
    google_client_secret     = "mock"
  }

  assert {
    condition = alltrue([
      for key, app in cloudflare_zero_trust_access_application.this :
      key == "kas-keluarga" ? (
        app.allowed_idps == toset(["google"]) && app.auto_redirect_to_identity && app.session_duration == "720h"
        ) : (
        app.allowed_idps == toset(["cloudflare", "existing"]) && !app.auto_redirect_to_identity && app.session_duration == "24h"
      )
    ])
    error_message = "Only Kas Keluarga should use Google Instant Authentication for 30 days."
  }

  assert {
    condition = (
      one(cloudflare_zero_trust_access_policy.kas_keluarga.include).email.email == "family" &&
      one(cloudflare_zero_trust_access_policy.kas_keluarga.require).login_method.id == "google"
    )
    error_message = "Kas Keluarga must require both Google login and a listed email."
  }
}

run "reject_incomplete_credentials" {
  command = plan
  variables {
    kas_keluarga_google_mode = "enabled"
    google_client_id         = "test.apps.googleusercontent.com"
  }
  expect_failures = [cloudflare_zero_trust_access_identity_provider.google[0]]
}

run "reject_missing_client_id" {
  command = plan
  variables {
    kas_keluarga_google_mode = "prepare"
    google_client_secret     = "mock"
  }
  expect_failures = [cloudflare_zero_trust_access_identity_provider.google[0]]
}

run "reject_premature_cutover" {
  command = plan
  variables {
    kas_keluarga_google_mode = "enabled"
    google_client_id         = "test.apps.googleusercontent.com"
    google_client_secret     = "mock"
  }
  override_module {
    target          = module.login_methods
    override_during = plan
    outputs         = { types_by_id = { otp = "onetimepin" } }
  }
  expect_failures = [cloudflare_zero_trust_access_identity_provider.google[0]]
}

run "reject_missing_fallback" {
  command = plan
  variables {
    kas_keluarga_google_mode = "prepare"
  }
  override_module {
    target          = module.login_methods
    override_during = plan
    outputs         = { types_by_id = { google = "google" } }
  }
  expect_failures = [cloudflare_zero_trust_access_policy.kas_keluarga]
}
