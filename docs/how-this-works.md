---
title: How this project runs
updated: 2026-11-24
---

# How this project runs

## Where things live
| What | Where | Lifetime |
|---|---|---|
| Canonical domain, strategy, invariants, stack, and system specs, glossary, and active proposals | `specs/` (`INDEX.md`, `DOMAIN.md`, `STRATEGY.md`, `INVARIANTS.md`, `STACK.md`, `SYSTEM.md`, `GLOSSARY.md`, `changes/`) | living truth; deltas deleted on merge |
| Lab knowledge (proof, cost, decisions, what broke) | `labs/NN-*/README.md` | while the lab exists |
| Cross-lab docs | `docs/`, max 8 files ([index](index.md)) | replaced, never appended |
| Active work items, priorities and handoffs | Linear: `yaaf-some` / team `Stator` (`STAT`) linking to Git specs | closes with the issue |
| Execution tracks (`Roadmap`) and thin `Control center` pointer | Linear `Process` (`P-STAT-1`): `Roadmap` and `Control center` pointer to `specs/` | kept current |
| Change review | PR description and comments | closes with the PR |
| Agent rules, skills and hooks | `AGENTS.md` and `.agents/` | kept current |

## Operating loop (General and squads)
Yaaf leads strategy as the General; squads handle tactical execution via four skills in `.agents/skills/`:
1. **Design (`stator-elephant`):** interviews the General and drafts `specs/changes/<slug>/` (`proposal.md` + `tasks.md`) with zero implementation code.
2. **Gate (`stator-goldfish`):** runs a stateless, zero-context cold-eyes review (1 lens for clarity/gaps, 2nd lens for infra/trust/cost) until `PASS`.
3. **Execute (`stator-execute`):** runs each atomic task in a fresh context bounded by its Context Manifest (well inside 200k tokens) with atomic commits.
4. **Sync (`stator-living-docs`):** merges deltas into canonical `specs/`, deletes `specs/changes/<slug>/`, runs all linters, and opens one PR.

## Automation loop (deterministic + bounded AI)
Scheduled and event-driven runs separate state collection from LLM reasoning so untrusted web/issue text never touches write credentials:

```mermaid
flowchart LR
  trig["1. Trigger<br/>cron / webhook / dispatch"] --> col["2. Collect<br/>deterministic JSON script"]
  col --> llm["3. Reason<br/>read-only LLM / gh-aw<br/>(no write tokens, egress wall)"]
  llm --> gate["4. Gate<br/>schema, docs-lint, OPA, Zizmor"]
  gate --> act["5. Act<br/>stator-bot PR or Linear update"]
```

- **Board and repo health:** deterministic script checks open PRs, CI failures, `tools/docs-lint.py` and stale `STAT` issues (no LLM).
- **Weekly radar:** deterministic collector + bounded LLM step proposes a PR for [radar](radar.md) and `Idea` issues.
- **Launch digests** (next: Dec 5 re:Invent, `STAT-16`): feed collector + bounded synthesis mapped to Stator labs.

## The board (Linear)
- **Now** (max 2): In Progress · **Next**: Todo · **Later**: Backlog · **Ideas**: Backlog + `Idea` label.
- `Role` labels (`SA`, `Platform`, `Cloud`, `SRE`, `Security`, `AI Infra`, `Defense`) mark what each issue proves. `Process` marks meta work.
- New trends become `Idea` issues and a row in [radar](radar.md), never a plan rewrite.
- **GitHub webhook linking:** Branches (`<area>/stat-<N>-...`), commit trailers (`Part of STAT-<N>` / `Closes STAT-<N>`), and PR line 1 (`Closes STAT-<N>: <title>`) link automatically to Linear issues via the GitHub webhook.

## Real AWS without surprise bills
- Budgets at $5 / $15 / $30, Cost Anomaly Detection, and an automatic $30 labs kill-switch SCP in `platform/infra/foundation`.
- Mandatory tags (`project`, `lab`, `stack`, `ephemeral`) enforced by Checkov.
- Nightly reaper lists ephemeral resources (`reaper.yml`, currently dry-run `VERIFIED`; live 6h-age deletion and `make nuke` are `UNVERIFIED` until Lab 03).
- Agents write OpenTofu; GitHub Actions plans on PRs and applies after merge ([platform/infra](../platform/infra/README.md)). Only `bootstrap/` and `foundation/` run from Yaaf's terminal.

## Reading anywhere & writing a lab
- Read on GitHub web/mobile or open the repo as an Obsidian vault (`git pull` syncs it).
- To start a lab, copy `templates/lab-README.md` and follow [runbooks.md](runbooks.md). Lead with proof, include mocked `tofu test` suites, a cost receipt, inline "Why not X?" notes, and an explicit runbook with `Last drilled` status.
