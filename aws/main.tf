# IAM role that one external AWS account can assume with a shared external id.
terraform {
  required_version = ">= 1.8"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

data "aws_partition" "current" {}

resource "aws_iam_role" "auditor" {
  name        = var.name
  description = "Read-only access for an external auditor. Delete this role to revoke it."

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { AWS = "arn:${data.aws_partition.current.partition}:iam::${var.trusted_account_id}:root" }
      # Without the external id, another customer of the auditor could point it at this account.
      Condition = { StringEquals = { "sts:ExternalId" = var.external_id } }
    }]
  })
}

# Inventory, metrics and cost. It is narrower than the AWS managed policy ReadOnlyAccess, which
# also allows reading the objects in S3 and the items in DynamoDB.
resource "aws_iam_role_policy" "auditor" {
  name = "inventory-metrics-cost"
  role = aws_iam_role.auditor.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadConfiguration"
        Effect = "Allow"
        Action = [
          "autoscaling:Describe*",
          "bedrock:Get*", "bedrock:List*",
          "ce:Describe*", "ce:Get*", "ce:List*",
          "cloudwatch:Describe*", "cloudwatch:GetMetricData", "cloudwatch:ListMetrics",
          "compute-optimizer:Get*",
          "dynamodb:Describe*", "dynamodb:List*",
          "ec2:Describe*",
          "ecs:Describe*", "ecs:List*",
          "eks:Describe*", "eks:List*",
          "elasticloadbalancing:Describe*",
          "iam:GenerateCredentialReport", "iam:GetAccountSummary", "iam:GetCredentialReport", "iam:List*",
          "lambda:GetAccountSettings", "lambda:List*",
          "organizations:DescribeOrganization",
          "rds:Describe*", "rds:ListTagsForResource",
          "s3:GetBucketLocation", "s3:GetBucketPublicAccessBlock", "s3:GetBucketTagging",
          "s3:GetBucketVersioning", "s3:GetEncryptionConfiguration", "s3:ListAllMyBuckets",
          "sagemaker:Describe*", "sagemaker:List*",
          "tag:GetResources",
          "trustedadvisor:Describe*",
        ]
        Resource = "*"
      },
      {
        # The wildcards above would include these three, and startup scripts often contain secrets.
        Sid    = "NoStartupScripts"
        Effect = "Deny"
        Action = [
          "autoscaling:DescribeLaunchConfigurations",
          "ec2:DescribeInstanceAttribute",
          "ec2:DescribeLaunchTemplateVersions",
        ]
        Resource = "*"
      },
    ]
  })
}
