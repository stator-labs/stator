# Runbook: Lab 00 Kill-Switch Game Day, Reaper Check, and Teardown

- **Owner:** @yaaf-some (AWS apply / SSO) and @cody (offline tests / docs)
- **Service / Scope:** `platform/infra/foundation` (`runway-labs-kill-switch`, `runway-labs-deny-new-spend`), `labs/00-account-foundation/infra`, and `tools/reaper.py`
- **Automation Level:** Manual (AWS terminal SSO) + Automated (CI `tofu test` and nightly `Reaper`)
- **Last Drilled:** 2026-12-08
- **Drill Status:** PARTIAL

## Purpose

Verify Lab 00's `$30` kill-switch SCP (`runway-labs-deny-new-spend`), nightly reaper (`tools/reaper.py`), and teardown path (`make nuke` / `tofu destroy`) without leaving idle spend. Live `foundation/` mutations and `make nuke` are out of scope for agent sessions (Tier 3 rule: no AWS credentials in agent sessions).

## Trigger

- Monthly `$30` actual-spend budget threshold (`runway-labs-kill-switch`), OR
- Scheduled game-day drill before starting Lab 03 (ephemeral EKS).

## Preconditions & Access

- Local repo at `~/Code/stator` with `tofu` (`~> 1.13`), `python3`, `gh`, and `aws` CLI installed.
- For live AWS steps (Steps 3 to 5): Yaaf's terminal authenticated via IAM Identity Center (`aws sso login --profile stator` for Management, `stator-labs` for Labs). Never run live `aws` commands from an agent session.

## Procedure

### Step 1: Run offline mocked OpenTofu test suites

```bash
(cd labs/00-account-foundation/infra && tofu test) && (cd platform/infra/foundation && tofu test)
```

- **Expected output:** `Success! 3 passed, 0 failed.` (Lab 00) and `Success! 26 passed, 0 failed.` (foundation, including 5 kill-switch assertions).
- **Status:** VERIFIED

### Step 2: Verify reaper dry-run parser and latest OIDC workflow

```bash
printf '{"ResourceTagMappingList":[{"ResourceARN":"arn:aws:ec2:us-west-2:111111111111:instance/i-mock0001","Tags":[{"Key":"ephemeral","Value":"true"},{"Key":"lab","Value":"00"},{"Key":"project","Value":"stator"}]}]}' | python3 tools/reaper.py
gh run list --workflow=reaper.yml --limit 3
```

- **Expected output:** Markdown table masking account ID as `(account)`, and recent `Reaper` runs on `main` showing `completed success`.
- **Status:** VERIFIED

### Step 3: Kill-switch game day (`runway-labs-deny-new-spend`) [UNVERIFIED]

Run in Yaaf's Management SSO terminal (`AWS_PROFILE=stator`), then test in Labs (`AWS_PROFILE=stator-labs`):

```bash
# 1. Confirm STANDBY before test
aws budgets describe-budget-actions-for-budget --account-id "$(aws sts get-caller-identity --query Account --output text)" --budget-name runway-labs-kill-switch --query 'Actions[].{Status:Status,Target:Definition.ScpActionDefinition.TargetIds}'
# 2. Attach runway-labs-deny-new-spend to stator-labs OU
POLICY_ID=$(aws organizations list-policies --filter SERVICE_CONTROL_POLICY --query "Policies[?Name=='runway-labs-deny-new-spend'].Id" --output text)
OU_ID=$(aws organizations list-organizational-units-for-parent --parent-id "$(aws organizations list-roots --query 'Roots[0].Id' --output text)" --query "OrganizationalUnits[?Name=='stator-labs'].Id" --output text)
aws organizations attach-policy --policy-id "$POLICY_ID" --target-id "$OU_ID"
# 3. Verify spend-starting API is denied in Labs while read/delete stays allowed
AWS_PROFILE=stator-labs aws ec2 run-instances --dry-run --image-id ami-00000000 --instance-type t3.micro
AWS_PROFILE=stator-labs aws ec2 describe-instances --region us-west-2
# 4. Detach immediately after test
aws organizations detach-policy --policy-id "$POLICY_ID" --target-id "$OU_ID"
```

- **Expected output:** `ec2:RunInstances` returns explicit SCP deny; `ec2:DescribeInstances` succeeds; `detach-policy` restores normal state.
- **Status:** UNVERIFIED (requires Yaaf's Management SSO terminal)

### Step 4: 6-hour age live reaper check [UNVERIFIED]

- **Gap:** `tools/reaper.py` currently parses `tag:GetResources` JSON only (`stator-ci-reaper` has read-only tag permissions) and still filters `project != "runway"` instead of `"stator"`.
- **Planned check:** Add per-service creation-time lookup (`ec2:DescribeInstances`, `eks:DescribeCluster`) and delete permissions behind an explicit approval gate in Lab 03.
- **Status:** UNVERIFIED (not yet implemented)

### Step 5: `make nuke` teardown drill [UNVERIFIED]

- **Gap:** `make nuke` target does not exist yet in `platform/infra/` or `labs/00-account-foundation/` (scheduled to arrive with Lab 03 ephemeral clusters).
- **Current teardown:** `tofu destroy` per stack (`foundation/` keeps `prevent_destroy` on org, labs account, and trail bucket).
- **Status:** UNVERIFIED

## Verification

```bash
python3 tools/docs-lint.py && python3 tools/specs-lint.py && python3 tools/identifier-check.py
```

## Rollback / Abort Path

- If `runway-labs-deny-new-spend` blocks legitimate work after Step 3, run `aws organizations detach-policy --policy-id "$POLICY_ID" --target-id "$OU_ID"` using `stator-admin` SSO.

## Escalation

- Notify `@yaaf-some` if `runway-labs-kill-switch` leaves `STANDBY` unexpectedly or if `Reaper` fails on `main`. Log any failure in `labs/00-account-foundation/README.md` under `## What broke`.

## Drill Log

### 2026-12-08 (Partial offline and CI read-only drill by @cody)

```text
(cd labs/00-account-foundation/infra && tofu test) -> Success! 3 passed, 0 failed.
(cd platform/infra/foundation && tofu test) -> Success! 26 passed, 0 failed.
printf '{...}' | python3 tools/reaper.py -> exit 0, masked account as (account); flagged legacy project=runway check.
gh run list --workflow=reaper.yml --limit 3 -> 47828283841 (2026-12-07) completed success (stator-reaper OIDC).
Live AWS Steps 3-5 -> UNVERIFIED (Tier 3: no AWS credentials in agent session; make nuke and 6h age check not yet built).
```
