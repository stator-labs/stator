---
lab: "04"
title: "Golden Path"
status: idea
effort: "2 weekends"
cost_estimate: "~$0"
cost_spent: 0
roles: [Platform]
---

# Lab 04 · Golden Path

**Proof:** _not yet_

## Scenario
A new service currently takes two weeks to reach production because every repo starts from copy-paste and misses security or cost guardrails. Platform needs to cut time-to-first-deploy to one day.

## Requirements
- **Functional:** self-service template or CLI scaffolding a repo, CI pipeline, OIDC identity, SLO definitions and cost tags, with time-to-first-deploy measured.
- **SLO / reliability:** generated repos pass `docs-lint`, `tofu test` and CI checks on first push.
- **Cost ceiling:** `~$0` idle and per scaffold run.
- **Security & compliance:** scaffolds least-privilege IAM, `CODEOWNERS` on trust paths and mandatory cost tags by default.

## What I built
_Planned:_
- Backstage template or small CLI
- Scaffolds pipeline, identity, SLOs and cost tags already wired in

## Cost receipt
| Spent | Idle | Teardown |
|---|---|---|
| — | — | — |

## Operations
- **Prerequisites:** Lab 00 (Account Foundation), Lab 01 (Supply Chain Security), Lab 03 (Ephemeral EKS Clusters).
- **Last drilled:** `Never` (`UNVERIFIED`)
- **Purpose:** scaffold a new service repo with OIDC, CI gates, SLOs, and mandatory cost tags.
- **Steps:** run the scaffold CLI/template against a scratch repo and push to trigger CI (planned).
- **Verification:** generated repo passes `docs-lint`, `tofu test`, and `Workflows: lint` on first push.
- **Rollback:** delete the generated scratch repo or PR; no persistent AWS resources are created.
- **Teardown:** archive/delete scratch repo and run `make down` on any preview stack.

## Decisions
_None yet._

## What broke
_Nothing yet._

## What I'd change
_TBD._

**Target roles:** Platform
