output "tenant_id" {
  description = "Give this value to the auditor."
  value       = data.azurerm_subscription.current.tenant_id
}

output "subscription_id" {
  description = "Give this value to the auditor."
  value       = var.subscription_id
}

output "client_id" {
  description = "Give this value to the auditor."
  value       = azuread_application.auditor.client_id
}
