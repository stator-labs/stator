#!/usr/bin/env bash
# One-time setup on Yaaf's Mac: every GitHub call from this repo runs as stator-bot.
#   git: a repo-local credential helper (shared by all worktrees) mints a 1-hour bot token.
#   gh:  a zsh function sets GH_TOKEN to the bot token inside stator-labs/stator checkouts.
# It does not remove your own login: run the two logout commands it prints, so
# nothing can fall back to an admin token. Then any call that skips the bot fails (401).
set -euo pipefail

repo=$(git -C "$(dirname "$0")" rev-parse --path-format=absolute --git-common-dir | sed 's#/\.git$##')
cfg=~/.config/stator
[ -f "$cfg/stator-bot.pem" ] || { echo "Missing $cfg/stator-bot.pem (docs/bot-identity.md step 3)"; exit 1; }
[ -s "$cfg/app-id" ] || { echo "Missing $cfg/app-id"; exit 1; }
chmod 600 "$cfg/stator-bot.pem"

# git: the empty helper drops the inherited osxkeychain helper for this repo only.
git -C "$repo" config --local --unset-all credential.helper || true
git -C "$repo" config --local --add credential.helper ''
git -C "$repo" config --local --add credential.helper "!python3 \"$repo/tools/bot-token.py\" --git-credential"

# gh: a function, so each call gets a fresh token (shell snapshots keep functions, not old env).
cat > "$cfg/gh.zsh" <<ZSH
# Written by tools/bot-setup.sh. Inside stator-labs/stator, gh runs as stator-bot.
gh() {
  case "\$(git config --get remote.origin.url 2>/dev/null)" in
    *stator-labs/stator*) GH_TOKEN="\$(python3 "$repo/tools/bot-token.py" --token)" command gh "\$@" ;;
    *) command gh "\$@" ;;
  esac
}
ZSH
line="source $cfg/gh.zsh"
grep -qxF "$line" ~/.zshrc 2>/dev/null || echo "$line" >> ~/.zshrc

echo "stator-bot wired for git and gh in $repo."
echo "Now remove your own GitHub login from this Mac:"
echo "  gh auth logout --hostname github.com --user yaaf-some"
echo "  printf 'protocol=https\nhost=github.com\n\n' | git credential-osxkeychain erase"
