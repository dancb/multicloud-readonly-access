mock_provider "google" {
  mock_resource "google_iam_workload_identity_pool" {
    defaults = { name = "projects/1/locations/global/workloadIdentityPools/external-auditor-readonly" }
  }
  mock_resource "google_service_account" {
    defaults = {
      name   = "projects/demo/serviceAccounts/auditor@demo.iam.gserviceaccount.com"
      member = "serviceAccount:auditor@demo.iam.gserviceaccount.com"
    }
  }
}

variables {
  project_id   = "demo-project"
  oidc_issuer  = "https://issuer.test/oidc"
  oidc_subject = "customer:0001"
}

run "trusts_one_subject_without_keys" {
  command = apply

  assert {
    condition     = endswith(google_service_account_iam_member.federation.member, "/subject/customer:0001")
    error_message = "Only the given subject may impersonate the service account."
  }

  assert {
    condition     = google_iam_workload_identity_pool_provider.auditor.attribute_condition == "assertion.sub == 'customer:0001'"
    error_message = "The provider must reject every other subject."
  }

  assert {
    condition     = alltrue([for role in keys(google_project_iam_member.auditor) : can(regex("(iewer)$", role))])
    error_message = "Only viewer and reviewer roles may be granted."
  }

  assert {
    condition     = length(google_billing_account_iam_member.auditor) == 0
    error_message = "Billing access is granted only when it is asked for."
  }
}

run "rejects_wildcard_subject" {
  command = plan

  variables {
    oidc_subject = "customer:*"
  }

  expect_failures = [var.oidc_subject]
}
