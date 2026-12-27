output "role_arn" {
  description = "Give this value to the auditor."
  value       = aws_iam_role.auditor.arn
}
