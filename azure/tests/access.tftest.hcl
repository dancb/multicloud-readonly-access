mock_provider "azurerm" {
  mock_data "azurerm_subscription" {
    defaults = { id = "/subscriptions/00000000-0000-0000-0000-000000000000" }
  }
}

mock_provider "azuread" {
  mock_resource "azuread_application" {
    defaults = {
      id        = "/applications/00000000-0000-0000-0000-000000000001"
      client_id = "00000000-0000-0000-0000-000000000002"
    }
  }
  mock_resource "azuread_service_principal" {
    defaults = { object_id = "00000000-0000-0000-0000-000000000003" }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
  oidc_issuer     = "https://issuer.test/oidc"
  oidc_subject    = "customer:0001"
}

run "trusts_one_subject_with_reader_roles" {
  command = apply

  assert {
    condition     = azuread_application_federated_identity_credential.auditor.subject == "customer:0001"
    error_message = "Only the given subject may sign in."
  }

  assert {
    condition     = alltrue([for role in keys(azurerm_role_assignment.auditor) : endswith(role, "Reader")])
    error_message = "Only Reader roles may be assigned."
  }
}

run "rejects_wildcard_subject" {
  command = plan

  variables {
    oidc_subject = "customer:*"
  }

  expect_failures = [var.oidc_subject]
}
