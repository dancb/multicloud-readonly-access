variable "project_id" {
  type        = string
  description = "Project the auditor can read."
}

variable "oidc_issuer" {
  type        = string
  description = "HTTPS address of the auditor's OIDC issuer, exactly as it appears in the iss claim."

  validation {
    condition     = startswith(var.oidc_issuer, "https://")
    error_message = "The issuer must use HTTPS."
  }
}

variable "oidc_subject" {
  type        = string
  description = "Value of the sub claim that identifies you at the auditor. Only this subject gets access."

  validation {
    condition     = can(regex("^[A-Za-z0-9:_./@-]+$", var.oidc_subject))
    error_message = "Use the exact subject, without wildcards, quotes or spaces."
  }
}

variable "billing_account_id" {
  type        = string
  description = "Optional. Also lets the auditor read the budgets of this billing account."
  default     = null
}

variable "name" {
  type        = string
  description = "Id of the identity pool and the service account."
  default     = "external-auditor-readonly"
}
