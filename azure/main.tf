# Application that trusts tokens signed by an external OIDC issuer. There is no client secret.
terraform {
  required_version = ">= 1.8"

  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

data "azurerm_subscription" "current" {
  subscription_id = var.subscription_id
}

resource "azuread_application" "auditor" {
  display_name = var.name
  description  = "Read-only access for an external auditor. Delete this application to revoke it."
}

resource "azuread_service_principal" "auditor" {
  client_id = azuread_application.auditor.client_id
}

resource "azuread_application_federated_identity_credential" "auditor" {
  application_id = azuread_application.auditor.id
  display_name   = "external-oidc"
  description    = "Trusts one subject of one issuer."
  issuer         = var.oidc_issuer
  subject        = var.oidc_subject
  audiences      = ["api://AzureADTokenExchange"]
}

resource "azurerm_role_assignment" "auditor" {
  for_each = toset([
    "Reader",                 # inventory and configuration
    "Cost Management Reader", # cost and budgets
    "Security Reader",        # security posture
  ])

  scope                = data.azurerm_subscription.current.id
  role_definition_name = each.value
  principal_id         = azuread_service_principal.auditor.object_id
  principal_type       = "ServicePrincipal"
}
