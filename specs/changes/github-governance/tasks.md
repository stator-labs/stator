# GitHub governance: tasks

Tier legend: **T1** a PR Yaaf merges. **T2** Yaaf approves first; where stated, Yaaf makes the click himself. Every GitHub setting change is T2. One Linear issue per task. Order matters: tasks 1 to 3 come before anything touches `stator-labs/stator`.

## 1. Finish the bot identity on the Mac (STAT-57)
- **Context manifest:**
  - `tools/bot-setup.sh`
  - `tools/bot-token.py`
- **Change:** merge PR 64. Yaaf adds Actions, Checks and Commit statuses read to `stator-bot`, puts a new key at `~/.config/stator/stator-bot.pem` (mode 600), deletes old keys, runs `tools/bot-setup.sh`, then removes his own `gh` login and keychain entry. Tier T2, Yaaf's clicks.
- **Verify:** in an agent session `gh api user` fails, and a test PR shows as `stator-bot[bot]`.
- **Done when:** both checks pass.

## 2. Answer the open questions on a scratch repo
- **Context manifest:**
  - `specs/changes/github-governance/proposal.md`
- **Change:** create a public scratch repo in `stator-labs` with a stub required check, the two rulesets and a CODEOWNERS file. Install `stator-bot` on it. Run the 5 proofs. Tier T2 (new repo, rulesets); delete the repo afterwards (T2).
- **Verify:** each open question has a yes or no with a link to the PR or API response.
- **Done when:** the answers are written into the proposal; if question 1 or 2 is "no", the design is revised before task 4.

## 3. Break-glass owner account
- **Context manifest:**
  - `docs/human-in-the-loop.md`
- **Change:** Yaaf creates a second GitHub account with a hardware key, makes it org owner, and stores its recovery codes offline. Tier T2, Yaaf's clicks.
- **Verify:** the org lists 2 owners; the new account has 2FA with a security key.
- **Done when:** verified, and `docs/human-in-the-loop.md` says when the account is used.

## 4. Protect agent config files
- **Context manifest:**
  - `.github/CODEOWNERS`
- **Change:** add `/.claude/` and `/.mcp.json` to CODEOWNERS. Tier T1.
- **Verify:** a test PR touching `.claude/settings.json` requests Yaaf's review.
- **Done when:** merged.

## 5. Swap the ruleset
- **Context manifest:**
  - `specs/INVARIANTS.md`
  - `specs/STACK.md`
- **Change:** with the break-glass account, create `main · integrity` and `main · review` as in the proposal, then delete ruleset 27726573 (Admin `exempt`, merge queue). Turn on "Allow auto-merge" in repo settings. Tier T2, Yaaf's clicks.
- **Verify:** `gh api repos/stator-labs/stator/rules/branches/main` lists both rulesets; `current_user_can_bypass` is `never` for `stator-bot` on both.
- **Done when:** the 5 proofs pass on this repo.

## 6. Demote the day account
- **Context manifest:**
  - `docs/human-in-the-loop.md`
- **Change:** set `yaaf-some` to org member with the Maintain role on `stator`. Tier T2, done from the break-glass account.
- **Verify:** `yaaf-some` cannot open the ruleset settings page; it can still merge its own PR (proof 4).
- **Done when:** both hold.

## 7. Retire `Policy: trust paths`
- **Context manifest:**
  - `.github/workflows/policy.yml`
  - `.github/actions-policies/policy-check.json`
  - `AGENTS.md`
  - `docs/human-in-the-loop.md`
- **Change:** delete the workflow and its Actions event policy, drop it from required checks, and change AGENTS.md Tier 1 to "files without a code owner may auto-merge". Tier T2 (pipeline, repo-wide rules).
- **Verify:** a docs-only bot PR auto-merges; a `tools/` bot PR waits for Yaaf.
- **Done when:** merged and both PRs behave as stated.

## 8. Org hardening
- **Context manifest:**
  - `specs/STACK.md`
- **Change:** require 2FA, stop members creating repos, turn on secret scanning push protection, remove `runway-agent`. For `antigravity-for-github` (Administration and Secrets write), `claude` and `linear-code` (Workflows write): keep only what a named workflow uses, limited to `stator`, or uninstall. Tier T2, Yaaf's clicks.
- **Verify:** org settings show each change; `gh api orgs/stator-labs/installations` lists no install with Administration write.
- **Done when:** verified and STACK.md lists the remaining installs with their reason.

## 9. Merge deltas and delete this change
- **Context manifest:**
  - `specs/INVARIANTS.md`
  - `specs/STACK.md`
  - `specs/changes/github-governance/proposal.md`
- **Change:** write the deltas into canonical specs and delete `specs/changes/github-governance/`. Tier T1.
- **Verify:** `python3 tools/specs-lint.py` passes.
- **Done when:** merged.
