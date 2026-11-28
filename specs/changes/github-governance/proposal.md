# GitHub governance: every change to `main` goes through a PR

Status: proposal, not approved. Source: the STAT-57 handoff of 2026-11-28 and GitHub's "Governing agents" guide (Well-Architected, updated 2026-11-12). Steps are in [tasks.md](tasks.md).

## Goal

Many agents across several teams work on GitHub. Everyone, Yaaf included, changes `main` only through a PR with green checks. Yaaf's one extra power is merging his own PR without a second reviewer. Agents are GitHub Apps. GitHub enforces the rules; agent instructions are a second layer, not the guardrail.

## Why now

On 2026-11-28 a local agent pushed 2 commits to `main` (reverted in PR 60). It ran with Yaaf's `gh` login. Yaaf is an admin, and admins are `exempt` from the `main` ruleset, so GitHub ran no rules and wrote no audit entry.

## Deltas

**MODIFIED** [INVARIANTS.md](../../INVARIANTS.md) line 17: the single `main` ruleset becomes `main · integrity` (no bypass, admins included) plus `main · review`; `Policy: trust paths` leaves the required checks once code owner review replaces it.
**MODIFIED** [INVARIANTS.md](../../INVARIANTS.md) line 26: `stator-bot` exists for native CODEOWNERS separation; Merge Queue is dropped.
**ADDED** [INVARIANTS.md](../../INVARIANTS.md): no agent or App on any bypass list; only a break-glass owner account changes rulesets or org settings.
**ADDED** GitHub governance rules (the target below), in [STACK.md](../../STACK.md) under GitHub.
**REMOVED** the Admin `exempt` bypass entry, the merge queue rule, and the `runway-agent` machine user.

## The target on one screen

| Ruleset | Rules | Bypass |
|---|---|---|
| `main · integrity` | PR required (0 approvals), strict required checks, no force-push, no deletion | nobody |
| `main · review` | code owner review, last-push approval, resolve threads | user `yaaf-some`, `pull_request` mode |

- **Code owners** decide what needs a human. Trust paths (`.github/`, `.agents/`, `.claude/`, `AGENTS.md`, `CLAUDE.md`, `tools/`, `platform/`, `labs/*/infra/`, the four rule docs) are owned by Yaaf. Allow-listed docs have no owner, so a bot PR there merges on green checks alone.
- **Yaaf's day account** is an org member with the Maintain role: it can merge, but cannot edit rulesets, secrets or settings.
- **A break-glass owner account** with a hardware key is used only for rule and org changes. It is never logged in on the Mac.
- **Agents** get one GitHub App per team. Each token is narrowed per task (`repositories`, `permissions`) and expires in 1h. The private key never enters an agent session (PR 64).
- **Org:** 2FA required, members cannot create repos, secret scanning push protection on, org-wide app installs cut to what a named need uses.

### Why not one ruleset with Yaaf on the bypass list?
Bypass lifts every rule in that ruleset, so Yaaf could skip checks and push straight to `main`. Splitting lets him skip review only. Rulesets on one branch aggregate and the strictest rule wins, so the integrity rules still apply to him (to verify, see open question 1).

### Why not "require 1 approval" for everything?
With one human, every bot PR would wait on Yaaf, including the docs lane AGENTS.md lets agents auto-merge. Code owner review asks for Yaaf exactly where a trust path changes. It also makes `Policy: trust paths` redundant: GitHub enforces the same split natively.

### Why not keep the merge queue?
A merge queue blocks review bypass even when review sits in a separate ruleset (tested by codenote, 2026-03, and what happened on 2026-11-28: `pull_request` bypass left Yaaf unable to merge). With one human and low PR volume, strict checks plus auto-merge give the same "tested against latest `main`" result.

### Why Apps and not a machine user?
GitHub recommends Apps. Tokens are short-lived, scoped per request, and show as `<app>[bot]`. A machine user holds a long-lived token and takes a seat. `runway-agent` is the legacy example and goes.

## What GitHub's guide adds

The guide targets Enterprise plans; most of it (AI controls, SIEM streaming, managed settings) does not exist on Free. Three points apply here:
1. Don't add agents to bypass lists. Agent PRs pass the same gates as human PRs.
2. Protect agent config files (`AGENTS.md`, `CLAUDE.md`, `SKILL.md`, MCP config) with rulesets and CODEOWNERS. Today `.claude/settings.json`, which wires the guardrail hook, has no owner.
3. Sandbox local agent sessions so they cannot reach credentials they don't need (the point of STAT-57).

## Open questions (verify on a scratch repo first)

1. Does bypass in `main · review` leave `main · integrity`'s PR rule in force for Yaaf? Undocumented.
2. With no merge queue, can Yaaf merge his own trust-path PR with green checks and no approval, in `pull_request` mode?
3. Does an App's approval satisfy code owner review? Apps cannot be code owners, so it should not; prove it.
4. Can the Maintain role use `pull_request` bypass when the bypass actor is the user, not a role?

## Proof (5 test PRs, scratch repo, then this repo)

1. `stator-bot` pushes to `main`: refused.
2. A bot PR touching `tools/`: blocked until Yaaf approves.
3. A bot PR touching only `docs/`: merges on green checks.
4. Yaaf's own PR touching `tools/`: merges only with green checks, no approval.
5. Yaaf's direct push to `main`: refused, and an App approval on a trust-path PR does not unblock it.

## Effects

- STAT-34's "auto-merge via Merge Queue" lane becomes "auto-merge with strict checks".
- `.github/workflows/policy.yml` is retired once proof 2 and 3 pass, and dropped from required checks.
- AGENTS.md Tier 1 text changes from "allow-listed files" to "files without a code owner".
- Every feature used is on GitHub Free for a public repo.
- Yaaf's clicks: break-glass account, his own demotion to Maintain, app removals. Agents never hold owner rights.
