output "project_id" {
  description = "Give this value to the auditor."
  value       = var.project_id
}

output "workload_identity_provider" {
  description = "Give this value to the auditor. It is also the default audience of the token."
  value       = "//iam.googleapis.com/${google_iam_workload_identity_pool_provider.auditor.name}"
}

output "service_account_email" {
  description = "Give this value to the auditor."
  value       = google_service_account.auditor.email
}
