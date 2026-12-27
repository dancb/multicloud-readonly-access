mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  trusted_account_id = "111122223333"
  external_id        = "3f1c9a52-7d1e-4d0b-9a77-1f0f5f0c2b11"
}

run "trusts_one_account_with_external_id" {
  command = apply

  assert {
    condition     = jsondecode(aws_iam_role.auditor.assume_role_policy).Statement[0].Principal.AWS == "arn:aws:iam::111122223333:root"
    error_message = "Only the auditor's account may assume the role."
  }

  assert {
    condition     = jsondecode(aws_iam_role.auditor.assume_role_policy).Statement[0].Condition.StringEquals["sts:ExternalId"] == var.external_id
    error_message = "The external id must be required."
  }

  # GenerateCredentialReport is the one exception: it creates a report, not a resource.
  assert {
    condition = alltrue([
      for action in jsondecode(aws_iam_role_policy.auditor.policy).Statement[0].Action :
      can(regex(":(Describe|Get|List)", action)) || action == "iam:GenerateCredentialReport"
    ])
    error_message = "Every allowed action must be a read."
  }
}

run "rejects_short_external_id" {
  command = plan

  variables {
    external_id = "1234"
  }

  expect_failures = [var.external_id]
}
