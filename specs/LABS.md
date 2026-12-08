---
title: Stator labs specification and audit
updated: 2026-12-08
---

# Stator labs specification and audit

Lab 00 (`00-account-foundation`) is the exemplary baseline: mocked `tofu test` suites, a real cost receipt, inline "Why not X?" decisions, `What broke` / `What I'd change` logs, and an explicit runbook (`RUNBOOK.md`). Labs 01 to 11 and Lab D are **planned** (specs only; not built).

## 1. Lab status and runbook audit

| Lab | Status | Code | `tofu test` | Runbook status | Last drilled | Est. cost |
|---|---|---|---|---|---|---|
| `00` Account Foundation | In progress | `infra/` | 3/3 + 26/26 pass | `PARTIAL` ([RUNBOOK.md](../labs/00-account-foundation/RUNBOOK.md)) | 2026-12-08 | ~$0 |
| `01` Supply Chain Security | Planned (`next`) | None (`docs.yml` only) | Planned | `UNVERIFIED` (needs runbook) | Never | ~$0 |
| `02` Serverless vs K8s Cost | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | $5 to $15 |
| `03` Ephemeral EKS Clusters | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | $1 to $3/session |
| `04` Golden Path | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | ~$0 |
| `05` AI Agent Sandboxing | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | $1 to $3/session |
| `06` AI Agent Identity | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | $1 to $3/session |
| `07` AI Cost Attribution | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | $2 to $10 |
| `08` SLOs and Governed AIOps | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | ~$0 |
| `09` On-Prem Repatriation | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | ~$0 |
| `10` Backup and DR | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | <$3 |
| `11` Build vs Buy Analysis | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | ~$0 |
| `D` Disconnected Delivery | Planned (`idea`) | None | Planned | `UNVERIFIED` (needs runbook) | Never | ~$0 |

## 2. Refined spec outline for Labs 01 to 11 (+ D)

Every planned lab follows the Lab 00 template (`templates/lab-README.md`) and stays inside the `$30` monthly kill switch:

- **Lab 01 · Supply Chain Security** (`next`, `~$0`): Prereq: Lab 00. Spec: SHA-pinned workflows, digest-pinned images, SBOM + cosign, dependency cooldowns, OIDC restricted to `main`, `.pth` payload block drill. Mocked `tofu test` for OIDC trust conditions.
- **Lab 02 · Serverless vs Kubernetes Cost** (`idea`, `$5 to $15` total, `$0` idle): Prereq: Lab 00, Lab 01. Spec: `catalog-api` on Lambda, Lambda Managed Instances, and ECS/Fargate under k6 (1/10/50 rps), break-even curve. Mocked `tofu test` for IAM/VPC/tags.
- **Lab 03 · Ephemeral EKS Clusters** (`idea`, `$1 to $3/session`, `$0` idle): Prereq: Lab 00. Spec: EKS Auto Mode, Gateway API, Argo CD, `make up`/`make down`/`make nuke`, `tools/reaper.py` 6h-age deletion, `ingress2gateway` notes. Mocked `tofu test` for cluster/node IAM and tags.
- **Lab 04 · Golden Path** (`idea`, `~$0`): Prereq: Lab 00, Lab 01, Lab 03. Spec: service scaffold template with CI, OIDC, SLOs, `CODEOWNERS`, and mandatory tags.
- **Lab 05 · AI Agent Sandboxing** (`idea`, `$1 to $3/session`, `$0` idle): Prereq: Lab 00, Lab 03. Spec: `triage-agent` in local OpenShell and EKS Nitro Sandboxes (`isolated-sandbox`), deny-by-default egress, red-team probe log.
- **Lab 06 · AI Agent Identity and Audit** (`idea`, `$1 to $3/session`, `$0` idle): Prereq: Lab 00, Lab 03, Lab 05. Spec: EKS Pod Identity, SPIFFE/SPIRE IDs, MCP OAuth tool server, NIST agent-identity audit trail.
- **Lab 07 · AI Cost Attribution** (`idea`, `$2 to $10` total, `$0` idle): Prereq: Lab 00, Lab 05. Spec: Bedrock AI gateway with per-team/agent budgets, OTel GenAI traces, FOCUS cost export.
- **Lab 08 · SLOs and Governed AIOps** (`idea`, `~$0` idle): Prereq: Lab 00, Lab 03. Spec: OTel, Prometheus/Grafana burn-rate alerts linked to runbooks, read-only `stator-bot` triage PRs.
- **Lab 09 · On-Premises Repatriation** (`idea`, `~$0` AWS): Prereq: Lab 00, Lab 03. Spec: local k3s/Talos, KubeVirt VM, CloudNativePG, cloud-vs-colo TCO memo, RPO/RTO migration plan.
- **Lab 10 · Backup and Disaster Recovery** (`idea`, `<$3` total, `$0` idle): Prereq: Lab 00, Lab 09. Spec: CloudNativePG S3 backups (off-account copy), timed restore drill against RPO/RTO, blameless postmortem.
- **Lab 11 · Build vs Buy Analysis** (`idea`, `~$0` idle): Prereq: Lab 00, Lab 03. Spec: self-hosted OSS replacement for one SaaS tool, TCO with on-call/patching hours, upgrade runbook.
- **Lab D · Disconnected Delivery (optional)** (`idea`, `~$0` idle): Prereq: Lab 00, Lab 01, Lab 03. Spec: Zarf package, egress-blocked install, signed SBOM/policy evidence bundle.
