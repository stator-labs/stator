---
title: Bot identity (stator-bot)
updated: 2026-11-28
---

# Bot identity (`stator-bot`)

Using a personal GitHub token for agents breaks separation of duties: GitHub sees the bot's PRs as yours, so `CODEOWNERS` cannot require your review and org PAT scopes cause constant 403 errors. A dedicated GitHub App (`stator-bot`) fixes both in two minutes.

## How it works

```mermaid
flowchart LR
  agent["Agent / CI job"] -->|"mints 1h token"| app["stator-bot GitHub App"]
  app -->|"opens PR (never approves)"| pr["Pull request"]
  pr --> checks{"Mechanical checks<br/>lint, tests, OPA, Infracost"}
  checks -->|"Low risk (no CODEOWNERS hit)"| mq["Merge Queue -> auto-merge"]
  checks -->|"Trust path or risky plan"| yaaf["@yaaf-some reviews & merges"]
```

## 1. Create the GitHub App (2 minutes, once)
In GitHub, open **Organization settings (`stator-labs`) -> Developer settings -> GitHub Apps -> New GitHub App**:

| Setting | Value | Why |
|---|---|---|
| **App name** | `stator-bot` (or `stator-labs-bot`) | Shows as `stator-bot[bot]` on PRs and commits |
| **Homepage URL** | `https://github.com/stator-labs/stator` | Required by GitHub |
| **Webhook -> Active** | **Unchecked** | No webhook server needed |
| **Where can this app be installed?** | **Only on this account** (`stator-labs`) | Locks it to your org |

### Repository permissions (least privilege)
Leave every other permission at **No access**.

| Permission | Access | Why |
|---|---|---|
| **Contents** | Read and write | Push branches and commits |
| **Pull requests** | Read and write | Open PRs and enable auto-merge |
| **Metadata** | Read-only | Mandatory default |
| **Actions**, **Checks**, **Commit statuses** | Read-only | Agents read CI results (`gh pr checks`, `gh run view`) |
| **Workflows** | **No access** | Bot cannot rewrite `.github/workflows/` on its own |
| **Administration / Environments** | **No access** | Bot cannot touch rulesets or `aws-apply` |

After clicking **Create GitHub App**:
1. Note the **App ID** (numeric) and **Client ID**.
2. Click **Generate a private key** (downloads a `.pem` file; keep it outside the repo, never commit it).
3. Open **Install App** -> install on **`stator-labs/stator` only** (not all org repos). Note the **Installation ID** from the URL (`.../installations/<ID>`).

## 2. Wire it into GitHub Actions (CI)
Store two items in `stator-labs/stator` **Settings -> Secrets and variables -> Actions**:
- Variable: `STATOR_BOT_APP_ID` = `<App ID>`
- Secret: `STATOR_BOT_PRIVATE_KEY` = contents of the `.pem` file

Any workflow that opens PRs mints a 1-hour token with `actions/create-github-app-token` (pin by commit SHA):

```yaml
- id: bot-token
  uses: actions/create-github-app-token@<pinned-sha>
  with:
    app-id: ${{ vars.STATOR_BOT_APP_ID }}
    private-key: ${{ secrets.STATOR_BOT_PRIVATE_KEY }}
```

## 3. Run every local GitHub call as the bot
Save the App ID and `.pem` key once in `~/.config/stator/`, then run the setup script:

```bash
mkdir -p ~/.config/stator
mv ~/Downloads/stator-bot.*.private-key.pem ~/.config/stator/stator-bot.pem
echo "<your-app-id>" > ~/.config/stator/app-id
tools/bot-setup.sh
```

The script sets a repo-local git credential helper and a `gh` function, so `git push` and `gh` inside this repo mint a cached 1-hour bot token (`tools/bot-token.py`). Then remove your own login, which is the hard part of the guardrail:

```bash
gh auth logout --hostname github.com --user yaaf-some
printf 'protocol=https\nhost=github.com\n\n' | git credential-osxkeychain erase
```

With no owner token on the Mac, a call that skips the bot fails with a 401 instead of running as an admin. You merge in the browser, signed in with your passkey. The bot has no `Workflows` permission, so a change under `.github/workflows/` needs your push from the browser or a short-lived login.

**Why not trust the hook alone?** On 2026-11-28 an agent pushed 2 commits to `main` with Yaaf's admin token, which the ruleset exempts. A hook matches command text and can be bypassed; a missing credential cannot.

## 4. Enable real `CODEOWNERS` + Merge Queue on `main`
In `stator-labs/stator` **Settings -> Rules -> Rulesets (`main`)**:
1. Turn on **Require a pull request before merging** -> **Require review from Code Owners** (1 approval).
2. Turn on **Require merge queue** (free in the `stator-labs` org; workflows already listen on `merge_group`).
3. Keep `Docs: lint`, `Infrastructure: required checks`, `Policy: trust paths` and `Workflows: lint` required.

**Result:** `stator-bot[bot]` pushes branches and opens PRs. Safe PRs outside [CODEOWNERS](../.github/CODEOWNERS) pass CI and auto-merge through the Merge Queue. Trust-path PRs (`.github/`, `.agents/`, `platform/`, `labs/*/infra/`, `AGENTS.md`) require `@yaaf-some`'s approval, and `stator-bot[bot]` can never approve its own PR.
