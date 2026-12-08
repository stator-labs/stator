---
lab: "01"
title: "Supply Chain Security"
status: next
effort: "2 weekends"
cost_estimate: "~$0"
cost_spent: 0
roles: [Platform, Security, Defense]
---

# Lab 01 · Supply Chain Security

**Proof:** _not yet_

## Scenario
An upstream CI dependency was compromised (like tj-actions in 2025 and the 2026 Shai-Hulud / LiteLLM waves), and builds shipped with valid provenance. Today signing alone misses tampered dependencies and unpinned actions.

## Requirements
- **Functional:** signed artifacts, SBOM, provenance checked at deploy, pinned dependencies with a cooldown, and an incident playbook blocking a `.pth` startup-hook payload.
- **SLO / reliability:** CI policy and signature gates fail closed on every PR; zero unpinned actions or skipped checks.
- **Cost ceiling:** `~$0` idle and per run on public GitHub Actions.
- **Security & compliance:** SHA-pinned actions, digest-pinned images, OIDC minting restricted to `main`, SLSA/CIS CI supply-chain controls.

## What I built
- First SHA-pinned workflow: [`docs.yml`](../../.github/workflows/docs.yml) runs `tools/docs-lint.py` on every PR to `main`. Read-only token, no secrets, no stored git credentials. `actionlint` and `zizmor` (pedantic) report zero findings.

_Planned:_
- SHA-pinned actions everywhere, digest-pinned images
- SBOM + cosign + provenance
- Dependency cooldown, install scripts blocked
- OIDC minting restricted to main
- Replay a `.pth` startup-hook payload and show it blocked or detected

## Cost receipt
| Spent | Idle | Teardown |
|---|---|---|
| — | — | — |

## Operations
- **Prerequisites:** Lab 00 (Account Foundation).
- **Last drilled:** `Never` (`UNVERIFIED`)
- **Purpose:** verify SHA-pinned actions, digest-pinned images, OIDC ref restrictions, and `.pth` payload blocking.
- **Steps:** run `zizmor`, `actionlint`, mocked `tofu test` for OIDC trust conditions, and the `.pth` startup-hook probe (planned).
- **Verification:** `Workflows: lint` passes with zero findings and `tofu test` passes offline.
- **Rollback:** revert the workflow or dependency PR; no AWS state is created unless OIDC trust changes.
- **Teardown:** `tofu destroy` on any OIDC policy test stack (none created yet).

## Decisions
**Why not `actions/setup-python`?** The docs linter uses only the standard library and runs on any Python 3.9+. The `ubuntu-24.04` runner ships Python 3.12, and the runner label is pinned, so the version only moves when the label does. One fewer third-party action is one fewer thing to pin and trust.

**Why pin by SHA, not `@v7`?** A tag can be moved to a malicious commit; a commit SHA can't. The `# v7.0.1` comment keeps it readable. SHAs were resolved with `git ls-remote --tags`, not guessed.

**Why `persist-credentials: false`?** By default checkout writes the job token into `.git/config`, where any later step can read it. The docs linter never pushes, so the token isn't kept.

## What broke
_Nothing yet._

## What I'd change
_TBD._

**Target roles:** Platform, Security, Defense
