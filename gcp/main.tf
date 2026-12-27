# Workload Identity Federation: tokens from an external OIDC issuer can impersonate one read-only
# service account. No key is ever created.
terraform {
  required_version = ">= 1.8"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

provider "google" {
  project = var.project_id
}

data "google_project" "current" {
  project_id = var.project_id
}

resource "google_project_service" "required" {
  for_each = toset([
    "cloudasset.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "monitoring.googleapis.com",
    "recommender.googleapis.com",
    "sts.googleapis.com",
  ])

  service            = each.value
  disable_on_destroy = false # Something else in the project may need them.
}

resource "google_iam_workload_identity_pool" "auditor" {
  workload_identity_pool_id = var.name
  display_name              = "External auditor"
  depends_on                = [google_project_service.required]
}

resource "google_iam_workload_identity_pool_provider" "auditor" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.auditor.workload_identity_pool_id
  workload_identity_pool_provider_id = "external-oidc"
  attribute_mapping                  = { "google.subject" = "assertion.sub" }
  # Any other subject of the same issuer is rejected here, before reaching the service account.
  attribute_condition = "assertion.sub == '${var.oidc_subject}'"

  oidc {
    issuer_uri = var.oidc_issuer
  }
}

resource "google_service_account" "auditor" {
  account_id   = var.name
  display_name = "External auditor (read-only)"
  description  = "Delete this account to revoke the access."
  depends_on   = [google_project_service.required]
}

resource "google_project_iam_member" "auditor" {
  for_each = toset([
    "roles/viewer",
    "roles/cloudasset.viewer", # roles/viewer does not include listing assets
    "roles/iam.securityReviewer",
    "roles/monitoring.viewer",
    "roles/recommender.viewer",
  ])

  project = var.project_id
  role    = each.value
  member  = google_service_account.auditor.member
}

# Budgets live in the billing account, not in the project.
resource "google_billing_account_iam_member" "auditor" {
  count = var.billing_account_id == null ? 0 : 1

  billing_account_id = var.billing_account_id
  role               = "roles/billing.viewer"
  member             = google_service_account.auditor.member
}

resource "google_service_account_iam_member" "federation" {
  service_account_id = google_service_account.auditor.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.auditor.name}/subject/${var.oidc_subject}"
}
