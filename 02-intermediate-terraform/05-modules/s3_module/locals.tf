locals {
  is_public = var.acl != "private" || var.policy != null

  versioning_enabled = tobool(lookup(var.versioning, "enabled", false))
  versioning_status  = lookup(var.versioning, "status", local.versioning_enabled ? "Enabled" : "Suspended")
  mfa_delete_raw     = lookup(var.versioning, "mfa_delete", null)
  versioning_mfa     = local.mfa_delete_raw != null ? (tobool(local.mfa_delete_raw) ? "Enabled" : "Disabled") : null
}
