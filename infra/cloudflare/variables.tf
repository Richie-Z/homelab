variable "cloudflare_api_token" {
  type        = string
  description = "Cloudflare API token."
  sensitive   = true
}

variable "account_id" {
  type        = string
  description = "Cloudflare account ID."
}

variable "zone_id" {
  type        = string
  description = "Zone ID of dreadwrym.my.id."
}

variable "zone_name" {
  type        = string
  description = "Cloudflare zone name."
  default     = "dreadwrym.my.id"
}

variable "access_emails" {
  type        = set(string)
  description = "Email addresses allowed by the Access policy."
}

variable "kas_keluarga_emails" {
  type        = set(string)
  description = "Email addresses allowed by the Kas Keluarga Access policy."
}

variable "kas_keluarga_google_enabled" {
  type        = bool
  description = "Use Google-only Instant Authentication for Kas Keluarga."
  default     = false
  nullable    = false
}

variable "google_client_id" {
  type        = string
  description = "Google OAuth web client ID for Cloudflare Access."
  default     = ""
  nullable    = false
}

variable "google_client_secret" {
  type        = string
  description = "Google OAuth web client secret for Cloudflare Access."
  sensitive   = true
  default     = ""
  nullable    = false
}

variable "nine_router_emails" {
  type        = set(string)
  description = "Email addresses allowed by the 9router Access policy."
}
