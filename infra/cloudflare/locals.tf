locals {
  penpot_policy_id = "a1b6a0b1-6e3b-4628-9704-3c8018d96868"

  access_apps = {
    "9router" = {
      name         = "9router"
      destinations = ["9router.${var.zone_name}"]
      policy       = "nine_router"
    }
    "9router-v1" = {
      name         = "9router"
      destinations = ["9router.${var.zone_name}/v1"]
      policy       = "bypass"
    }
    alertmanager = {
      name         = "alertmanager"
      destinations = ["alertmanager.${var.zone_name}"]
      policy       = "email"
    }
    argocd = {
      name         = "argocd"
      destinations = ["argocd.${var.zone_name}"]
      policy       = "email"
    }
    grafana = {
      name         = "grafana"
      destinations = ["grafana.${var.zone_name}"]
      policy       = "email"
    }
    harbor = {
      name         = "harbor"
      destinations = ["harbor.${var.zone_name}"]
      policy       = "email"
    }
    harbor-v2 = {
      name         = "harbor"
      destinations = ["harbor.${var.zone_name}/v2", "harbor.${var.zone_name}/service/token*"]
      policy       = "bypass"
    }
    jenkins = {
      name         = "jenkins"
      destinations = ["jenkins.${var.zone_name}"]
      policy       = "email"
    }
    kaneo = {
      name         = "kaneo"
      destinations = ["kaneo.${var.zone_name}"]
      policy       = "email"
    }
    "kas-keluarga" = {
      name             = "kas-keluarga"
      destinations     = ["kas-keluarga.${var.zone_name}"]
      policy           = "kas_keluarga"
      google_login     = true
      session_duration = "720h"
    }
    multica = {
      name         = "multica"
      destinations = ["multica.${var.zone_name}"]
      policy       = "email"
    }
    penpot = {
      name         = "penpot"
      destinations = ["penpot.${var.zone_name}"]
      policy       = "email"
    }
    penpot-mcp = {
      name         = "penpot"
      destinations = ["penpot.${var.zone_name}/mcp"]
      policy       = "penpot"
    }
    paperclip = {
      name         = "paperclip"
      destinations = ["paperclip.${var.zone_name}"]
      policy       = "bypass"
    }
    prometheus = {
      name         = "prometheus"
      destinations = ["prometheus.${var.zone_name}"]
      policy       = "email"
    }
    ssh = {
      name         = "ssh"
      destinations = ["ssh.${var.zone_name}"]
      policy       = "email"
    }
    opencode = {
      name                = "opencode"
      destinations        = ["opencode.${var.zone_name}"]
      policy              = "email"
      additional_policies = ["opencode_mobile"]
    }
    nextcloud = {
      name         = "nextcloud"
      destinations = ["nextcloud.${var.zone_name}"]
      policy       = "email"
    }
    vaultwarden = {
      name         = "vaultwarden"
      destinations = ["vaultwarden.${var.zone_name}"]
      policy       = "email"
    }
    vaultwarden-client = {
      name = "vaultwarden-client"
      destinations = [
        "vaultwarden.${var.zone_name}/api/*",
        "vaultwarden.${var.zone_name}/identity/*",
        "vaultwarden.${var.zone_name}/notifications/*",
        "vaultwarden.${var.zone_name}/icons/*",
        "vaultwarden.${var.zone_name}/attachments/*",
        "vaultwarden.${var.zone_name}/events/*",
      ]
      policy = "bypass"
    }
  }

  google_login_apps = var.google_login_enabled ? [
    for key, app in local.access_apps : key if try(app.google_login, false)
  ] : []

  access_policy_ids = {
    email           = cloudflare_zero_trust_access_policy.email.id
    kas_keluarga    = cloudflare_zero_trust_access_policy.kas_keluarga.id
    nine_router     = cloudflare_zero_trust_access_policy.nine_router.id
    bypass          = cloudflare_zero_trust_access_policy.bypass.id
    penpot          = local.penpot_policy_id
    opencode_mobile = cloudflare_zero_trust_access_policy.opencode_mobile.id
  }

  tunnel_origin = "http://192.168.18.43:80"

  tunnel_apex = {
    hostname       = var.zone_name
    service        = local.tunnel_origin
    origin_request = null
  }

  tunnel_hosts = [
    { name = "ssh", service = "ssh://localhost:22", origin_request = {} },
    { name = "harbor" },
    { name = "jenkins" },
    { name = "kas-keluarga" },
    { name = "bench-check" },
    { name = "agentmemory" },
    { name = "grafana" },
    { name = "prometheus" },
    { name = "alertmanager" },
    { name = "9router" },
    { name = "omniroute" },
    { name = "argocd" },
    { name = "multica" },
    { name = "penpot" },
    { name = "paperclip" },
    { name = "opencode", service = "http://127.0.0.1:49374" },
    { name = "nextcloud" },
    { name = "vaultwarden" },
    { name = "kaneo" },
  ]

  tunnel_ingress = [
    for host in local.tunnel_hosts : {
      hostname       = "${host.name}.${var.zone_name}"
      service        = try(host.service, local.tunnel_origin)
      origin_request = try(host.origin_request, null)
    }
  ]
}
