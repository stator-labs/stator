# platform/infra

OpenTofu stacks. GitHub Actions plans every PR, then plans every CI stack on `main` and applies exactly that saved plan ([infrastructure.yml](../../.github/workflows/infrastructure.yml), [plan.yml](../../.github/workflows/plan.yml), [apply.yml](../../.github/workflows/apply.yml)). Small safe plans apply in `aws-apply-auto`; the rest wait for Yaaf in `aws-apply`, linked from the "Infrastructure: apply waiting" issue. Terminal-only stacks (`ci: false` in [stacks.json](../stacks.json)) run from Yaaf's terminal.

```mermaid
flowchart LR
  subgraph terminal["Yaaf's terminal (Identity Center SSO)"]
    boot["bootstrap/<br/>state bucket, OIDC, CI roles"]
    fnd["foundation/<br/>Org, SCPs, Trail, Budgets, $30 kill switch"]
  end
  subgraph ci["GitHub Actions (OIDC, no static keys)"]
    pr["PR -> stator-ci-plan-pr (read-only)"]
    main["main -> stator-ci-plan-main<br/>saves plan + SHA-256"]
    apply["aws-apply-auto, or aws-apply after approval<br/>-> stator-ci-apply (bounded)"]
  end
  fnd -->|governs| labs["labs/*/infra/ (EKS, Lambda, agents)"]
  pr --> labs
  main --> apply
  apply --> labs
```

## Layout
- **One folder per stack:** `platform/infra/<stack>/` or `labs/<lab>/infra/`.
- **`bootstrap/`** (terminal-only, management): the management state bucket only. No OIDC provider and no CI role: SCPs do not apply to the management account, so nothing there is CI-reachable.
- **`labs-bootstrap/`** (terminal-only, labs account): `stator-tfstate-<account>` bucket, GitHub OIDC provider, `stator-boundary`, and the CI roles. The CI roles come from [`modules/ci-roles`](modules/ci-roles/README.md) under `/stator/platform/`: `stator-ci-plan-pr`, `stator-ci-plan-main`, `stator-ci-apply`, `stator-ci-reaper`. `make cutover` sets only `AWS_LABS_ACCOUNT_ID` and `AWS_REGION`. Run `make plan`, then `make apply`; `make cutover` once after the first apply.
- **`foundation/`** (terminal-only): AWS Organization, `runway-labs` account in `stator-labs` OU, guardrail SCPs (`runway-labs-guardrails`, and `stator-protect-platform`, which lets only the `stator-admin` SSO role change CI roles, the boundary, the OIDC provider or state bucket settings), the `stator-s3-perimeter` RCP, the `stator-ec2-baseline` declarative policy, the `stator-required-tags` tag policy, centralized root access, 90-day org CloudTrail, IAM Access Analyzer, root sign-in alert, Identity Center, budgets ($5/$15/$30), anomaly monitor and the $30 labs kill-switch SCP (`kill-switch.tf`). Personal values live in git-ignored `foundation.auto.tfvars`.
- **`modules/`**: shared modules. Changing them plans every stack.

## Stack rules
- **State:** S3 backend, key `<state_key or id>/terraform.tfstate` from [`platform/stacks.json`](../stacks.json), `use_lockfile = true`. CI derives the bucket from `AWS_LABS_ACCOUNT_ID` (`tools/ci-target.sh`) and passes it with `-backend-config`, so no account ID sits in git. Checked by `tools/tofu-stacks.py check`.
- **Tags:** every `provider "aws"` sets `default_tags`: `project = "stator"`, `lab` (`00`..`11`, `d` or `platform`), `stack` (its ID in `stacks.json`) and `ephemeral` (`true` or `false`). Checked by Checkov `CKV_STATOR_1` ([tools/checkov](../../tools/checkov/)). Labs-account stacks also set `tag_policy_compliance = "error"`, so the plan fails when a resource lacks a tag the `stator-required-tags` policy requires (EC2 and S3 buckets).
- **IAM:** roles and policies live under `/runway/` (`/stator/` after Step B) and attach `permissions_boundary`.
- **OIDC roles:** declare `variable "github_sub_prefix"` (no default). Only terminal-only stacks hold OIDC roles, so the bootstrap scripts pass it and CI never does.
- **Providers:** CI plans only stacks whose lockfile lists allowed providers (`aws`, `random`, `tls`). `tools/provider-allowlist.py` runs from `main` before `tofu init`, because plan runs provider code with AWS credentials.
- **Secrets:** CI jobs that plan get no secrets. A PR plan runs the PR's code, so it can read anything passed to it.
- **Lock file:** commit `.terraform.lock.hcl` (`linux_amd64` + `darwin_arm64`). CI runs `-lockfile=readonly`.

## Add a stack
1. List it in [`platform/stacks.json`](../stacks.json): `dir`, `account` (`labs`), `ci: true`, `floor` (`auto` or `manual`). `tofu-stacks.py check` fails on an unlisted stack. Until the entry is on `main`, the gate sends the stack's plans to `manual`.
2. Add `versions.tf` (update `key`, `lab` and `stack`):
   ```hcl
   terraform {
     required_version = "~> 1.13"
     required_providers {
       aws = { source = "hashicorp/aws", version = "~> 6.73" }
     }
     backend "s3" {
       key          = "03-ephemeral-eks/terraform.tfstate"
       region       = "us-west-2"
       encrypt      = true
       use_lockfile = true
     }
   }

   provider "aws" {
     region                = "us-west-2"
     tag_policy_compliance = "error"
     default_tags {
       tags = { project = "stator", lab = "03", stack = "lab03", ephemeral = "true" }
     }
   }
   ```
3. Lock providers: `tofu init -backend=false && tofu providers lock -platform=linux_amd64 -platform=darwin_arm64`.
4. Open a PR for the plan comment and merge. Auto-lane changes apply on their own; manual-lane changes wait: open the "Infrastructure: apply waiting" issue and follow its three steps.

To delete a stack: merge a PR emptying its `.tf` resources first, then a PR deleting the folder.

## Terminal-only runbooks (Yaaf)

### Apply `foundation/` (initial setup)
1. Enable IAM Identity Center (org instance) in `us-east-1` via Console.
2. Check `aws organizations list-aws-service-access-for-organization`; ensure every listed service is in `service_access_principals`.
3. Turn off IAM role manager in management: `aws iam put-account-properties --properties RoleManager/Enabled=false`.
4. `make plan` and `make apply` build `foundation.auto.tfvars` from live AWS values when it is missing. `FORCE=1 make tfvars` rebuilds it.
5. Run `make plan` (expect additions only, no destroys) then `make apply`. Confirm the SNS email and delete any legacy IAM admin user.

### Verify the budget kill switch (applied 2026-11-21)
```bash
aws budgets describe-budget-actions-for-budget \
  --account-id "$(aws sts get-caller-identity --query Account --output text)" \
  --budget-name runway-labs-kill-switch --query 'Actions[].Status'
# Expected: ["STANDBY"]
```
Game day (`STAT-36` Step D): attach and detach `runway-labs-deny-new-spend` by hand and log the result in `labs/00-account-foundation/README.md`.

## Decisions
**Why is `foundation/` terminal-only?** It controls the organization, SCPs and human sign-in. Giving CI those rights would let one PR rewrite its own guardrails.

**Why import the organization instead of creating it?** It already existed with centralized root access enabled. Importing brought it under code without recreation; the temporary `import` block was removed after apply so `tofu test` runs cleanly.

**Why do budgets and the kill switch live in `foundation/`?** Only the management account sees org-wide spend and can attach SCPs. Once CI moves to the labs account (`STAT-36`), CI cannot manage management budgets or attach SCPs.
