variable "trusted_account_id" {
  type        = string
  description = "AWS account of the auditor, the only one that can assume the role."

  validation {
    condition     = can(regex("^[0-9]{12}$", var.trusted_account_id))
    error_message = "An AWS account id has 12 digits."
  }
}

variable "external_id" {
  type        = string
  description = "Unique value agreed with the auditor. It is not a secret, but it must not be guessable."

  validation {
    condition     = length(var.external_id) >= 16
    error_message = "Use at least 16 characters, for instance a UUID."
  }
}

variable "name" {
  type        = string
  description = "Name of the role."
  default     = "external-auditor-readonly"
}
