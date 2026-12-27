# Read-only access for an external auditor on AWS, Azure and Google Cloud

[![CI](https://github.com/dancb/multicloud-readonly-access/actions/workflows/ci.yml/badge.svg)](https://github.com/dancb/multicloud-readonly-access/actions/workflows/ci.yml)

Three small **OpenTofu** configurations that let a third party, such as a cost or security review tool,
read your cloud accounts **without sharing a key, a password or a certificate**.

> The code is validated and tested against mocked providers. It was not applied to real accounts in this
> form. Review every permission before you grant it.

## The problem it solves

Vendors that analyze a cloud account often ask for an access key. Keys get copied, forgotten and leaked.
Each cloud has a way to trust an identity instead: access can be limited to one party, leaves an audit
trail and is revoked by deleting one resource.

## How it works

```mermaid
flowchart LR
    A["Auditor"]
    A -->|"AssumeRole + external id"| R["IAM role"]
    A -->|"signed OIDC token"| F["Federated credential"]
    A -->|"signed OIDC token"| W["Workload Identity<br/>Federation"]

    subgraph AWS["AWS"]
        R --> RP["Inventory, metrics, cost"]
    end
    subgraph AZ["Azure"]
        F --> AR["Reader roles<br/>on one subscription"]
    end
    subgraph GC["Google Cloud"]
        W --> SA["Service account<br/>without keys"] --> GR["Viewer roles<br/>on one project"]
    end
```

| Cloud | Who is trusted | What it can read | Revoke by deleting |
|---|---|---|---|
| AWS | One account that presents the agreed external id | Configuration, metrics and cost | The role |
| Azure | One subject of one OIDC issuer | `Reader`, `Cost Management Reader`, `Security Reader` | The application |
| Google Cloud | One subject of one OIDC issuer | Viewer roles, asset inventory and recommendations | The service account |

## Use

You need [OpenTofu](https://opentofu.org) 1.8 or later and permission to manage identities in the account.
The auditor gives you the values in angle brackets.

**AWS**

```bash
cd aws
tofu init
tofu apply -var trusted_account_id=<12-digit-account> -var external_id=<external-id>
```

**Azure**

```bash
cd azure
tofu init
tofu apply -var subscription_id=<your-subscription> \
  -var oidc_issuer=<https://issuer> -var oidc_subject=<subject>
```

**Google Cloud**

```bash
cd gcp
tofu init
tofu apply -var project_id=<your-project> \
  -var oidc_issuer=<https://issuer> -var oidc_subject=<subject>
```

Each one prints the values to send back to the auditor. None of them is a secret. State is kept locally
unless you add a backend. To revoke the access, run `tofu destroy` with the same variables.

## What "read-only" does and does not cover

- **AWS.** The policy leaves out the contents of S3 objects and DynamoDB items, which the managed policy
  `ReadOnlyAccess` includes. It denies the calls that return EC2 startup scripts. Function and container
  settings are readable, and that can include environment variables: keep secrets in Secrets Manager.
- **Azure.** `Cost Management Reader` also allows opening support tickets (`Microsoft.Support/*`). It
  cannot change resources, but it is not strictly a read.
- **Google Cloud.** `roles/viewer` is broad and can read some data, not only configuration. Replace it
  with narrower roles if the project holds sensitive information.
- `iam:GenerateCredentialReport` in AWS creates a report. It is the only allowed action there that is not
  a plain read.

## Tests

```bash
cd aws && tofu init -backend=false && tofu test
```

The same command works in `azure` and `gcp`. The tests need no account. They check that only one party is
trusted, that every permission is a read, and that wildcards and short external ids are rejected.

## Author

**Daniel Carrasco**, AWS & Kubernetes Architect

Released under the [MIT License](LICENSE).
