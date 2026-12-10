# terraform-aws-platform

[![CI](https://github.com/srilaxmiganjipalli89-ly/terraform-aws-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/srilaxmiganjipalli89-ly/terraform-aws-platform/actions/workflows/ci.yml)
![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.10-7B42BC?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-EKS%20%7C%20VPC%20%7C%20IAM-232F3E?logo=amazonwebservices&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

Reusable Terraform modules that provision a production-style AWS foundation (network, EKS cluster and IAM), delivered through a pull-request-driven GitHub Actions pipeline that formats, validates, tests, lints, scans, plans and applies, with no long-lived AWS keys anywhere.

> **Status:** an independent portfolio project, built from scratch. It contains no employer code, configuration or data. Static checks run on every push. The plan and apply jobs switch on once an AWS account is connected (see [Getting started](#getting-started)).

---

## The problem

Teams often copy infrastructure code between environments. The copies drift apart, reviews only see code diffs instead of real infrastructure changes, and CI pipelines end up holding powerful static AWS keys.

This repository shows a different approach:

- **One set of modules, many environments.** dev, staging and prod differ only in a small `terraform.tfvars` file.
- **Every change is reviewed as a plan.** CI posts the real `terraform plan` for each environment to the pull request.
- **Keyless CI.** GitHub Actions authenticates to AWS with short-lived OIDC tokens. A read-only role plans; a separate role, usable only from protected GitHub environments, applies.
- **Security checks are gates, not reports.** Checkov and TFLint fail the build, and every skipped check is written down with its reason.

## Architecture

### Delivery pipeline

```mermaid
flowchart LR
    PR[Pull request] --> CHECKS

    subgraph CHECKS[CI checks · no AWS access]
        direction TB
        F[terraform fmt] --> V[validate every root]
        V --> T[terraform test<br/>mocked provider]
        L[TFLint]
        S[Checkov]
    end

    CHECKS --> PLAN[Plan per environment<br/>read-only OIDC role<br/>posted to the PR]
    PLAN -->|review and merge| DEV[Apply dev]
    DEV --> STG[Apply staging<br/>required reviewer]
    STG --> PRD[Apply prod<br/>required reviewer]
```

### What each environment gets

```mermaid
flowchart TB
    subgraph VPC["VPC (one /16 per environment)"]
        direction TB
        subgraph PUB[Public subnets · one per AZ]
            IGW[Internet gateway]
            NAT[NAT gateway<br/>1 shared or 1 per AZ]
        end
        subgraph PRIV[Private subnets · one per AZ]
            CP[EKS control plane ENIs]
            NG[Managed node group]
        end
        FL[(VPC flow logs<br/>CloudWatch)]
    end

    NG -->|egress| NAT --> IGW
    KMS[KMS key] -.encrypts secrets.-> CP
    OIDC[IRSA OIDC provider] -.pod IAM roles.-> NG
    STATE[(S3 state bucket<br/>versioned · encrypted<br/>native locking)]
```

| | dev | staging | prod |
|---|---|---|---|
| Availability zones | 2 | 2 | 3 |
| NAT gateways | 1 shared | 1 shared | 1 per AZ |
| Nodes | t3.medium, Spot, 1 to 3 | t3.large, On-Demand, 2 to 4 | m6i.large, On-Demand, 3 to 6 |
| Kubernetes API | public, CIDR-restricted | public, CIDR-restricted | private only |

## Repository layout

```
.
├── bootstrap/               # One-time stack: state bucket + GitHub OIDC roles (local state)
├── platform/                # Root module that composes vpc + eks for one environment
├── environments/
│   ├── dev/                 # terraform.tfvars + backend.hcl
│   ├── staging/
│   └── prod/
├── modules/
│   ├── vpc/                 # Subnets, routing, NAT, flow logs, locked-down default SG
│   │   └── tests/           # terraform test with a mocked AWS provider
│   ├── eks/                 # Cluster, node group, add-ons, KMS, IRSA, access entries
│   └── github-oidc/         # OIDC provider, plan role, apply role
├── .github/workflows/
│   ├── ci.yml               # fmt, validate, test, tflint, checkov, plan on PRs
│   ├── apply.yml            # dev, then staging, then prod on merge to main
│   ├── destroy.yml          # manual tear-down for dev or staging
│   └── _deploy.yml          # reusable deploy job shared by apply and destroy
├── .checkov.yaml            # scan config, every skipped check documented
└── .tflint.hcl
```

## Design decisions

**Modules are built from plain AWS resources.** Community modules are excellent, but writing the VPC and EKS modules from `aws_*` resources makes every design choice visible and reviewable here.

**Partial backend configuration.** `platform/` declares `backend "s3" {}`. Each environment supplies its own state key in `environments/<env>/backend.hcl`, and CI passes the bucket name at init time. One root module, isolated state per environment, no copy-and-paste.

**Native S3 state locking.** Terraform 1.10 added `use_lockfile`, which locks with a small object in the state bucket. That removes the DynamoDB lock table older setups need.

**Two IAM roles for CI, trusted by different OIDC subjects.**
- `*-github-plan` is read-only and trusts `pull_request` and `main` tokens, so any PR can produce a plan but cannot change anything.
- `*-github-apply` trusts only `environment:dev|staging|prod` tokens. Those exist only inside jobs bound to a GitHub environment, where required reviewers can gate them.

**Stable subnet math.** A /16 splits into /20 blocks: public subnets take the lower half and private subnets the upper half. Adding an AZ or moving from one NAT gateway to one per AZ never re-addresses existing subnets. Each AZ also has its own private route table for the same reason.

**EKS hardening defaults.** Secrets are envelope-encrypted with a rotating KMS key. All five control plane log types are on, with Terraform-managed retention. Access uses EKS access entries (`authentication_mode = "API"`) instead of the `aws-auth` ConfigMap. The private endpoint is always on, and the public endpoint is off unless an environment turns it on. An IRSA OIDC provider is ready for workload roles.

**Autoscaler-friendly node groups.** `desired_size` is ignored after creation, so a cluster autoscaler or Karpenter can own the node count without Terraform reverting it.

## Testing and quality gates

| Gate | Tool | Needs AWS? |
|---|---|---|
| Formatting | `terraform fmt -check -recursive` | No |
| Syntax and types | `terraform validate` on every root and module | No |
| Unit tests | `terraform test` with `mock_provider "aws"` (subnet counts, NAT modes, CIDR layout, input validation) | No |
| Lint | TFLint with the Terraform and AWS rulesets | No |
| Security | Checkov on Terraform and GitHub Actions workflows | No |
| Change review | `terraform plan` per environment, posted to the PR | Yes |

Run the same checks locally with `make check`.

## Getting started

### 1. Prerequisites

- Terraform 1.10 or newer and the AWS CLI, signed in to an AWS account you control
- Optional: TFLint and Checkov (`pip install checkov`) for local checks

> ⚠️ **Cost:** EKS control planes, NAT gateways and EC2 nodes are billed by the hour while they exist. The CI checks are free and need no AWS account. If you apply an environment to try it out, destroy it afterwards with the **Destroy** workflow or `make destroy ENV=dev BUCKET=...`.

### 2. Bootstrap the state bucket and CI roles (once)

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars   # set github_owner and github_repo
terraform init
terraform apply
```

Note the three outputs: `state_bucket`, `plan_role_arn` and `apply_role_arn`.

Bootstrap keeps its own state locally because it creates the bucket. Keep that `terraform.tfstate` somewhere safe, or move it into the new bucket by adding an `s3` backend block and running `terraform init -migrate-state`.

### 3. Connect GitHub to AWS

In the repository, open **Settings → Secrets and variables → Actions → Variables** and add:

| Variable | Value |
|---|---|
| `TF_STATE_BUCKET` | the `state_bucket` output |
| `AWS_PLAN_ROLE_ARN` | the `plan_role_arn` output |
| `AWS_APPLY_ROLE_ARN` | the `apply_role_arn` output |
| `AWS_REGION` | `us-east-1` (optional, this is the default) |

These are role ARNs, not secrets. No AWS keys are stored anywhere.

Then under **Settings → Environments**, create `dev`, `staging` and `prod`, and add yourself as a required reviewer on `staging` and `prod`.

### 4. Work through pull requests

Open a PR that changes `environments/dev/terraform.tfvars` (for example, set `public_access_cidrs` to your IP). CI posts a plan for each environment. Merging to `main` applies dev, then waits for approval before staging and prod.

### Running locally

```bash
make plan  ENV=dev BUCKET=<state_bucket>
make apply
aws eks update-kubeconfig --region us-east-1 --name tap-dev
kubectl get nodes
```

## Known trade-offs

These are deliberate simplifications, also listed with reasons in [`.checkov.yaml`](.checkov.yaml):

- The apply role uses `AdministratorAccess` because it must create IAM roles for EKS. In a real organization, replace it through `apply_policy_arns` with a scoped policy plus a permissions boundary.
- The state bucket uses SSE-S3 encryption and no access logging, to keep bootstrap a single small stack.
- Every environment lives in one AWS account. A real setup would give each environment its own account under AWS Organizations.

## Roadmap

- [ ] Karpenter for node autoscaling
- [ ] Argo CD bootstrap for GitOps application delivery
- [ ] Infracost estimates on every pull request
- [ ] Per-environment AWS accounts with cross-account roles
- [ ] Scoped apply policy with a permissions boundary

## License

[MIT](LICENSE) © Srilaxmi Ganjipalli
