#!/usr/bin/env python3
"""Mint a 1-hour GitHub App installation token for stator-bot.

Reads the App ID from STATOR_BOT_APP_ID or ~/.config/stator/app-id, and the
private key from STATOR_BOT_KEY_PATH or ~/.config/stator/stator-bot.pem.
Tokens are cached in ~/.cache/stator/bot-token.json (mode 600) and reused until
10 minutes before they expire, so every call is cheap.
Never prints the token to stderr or logs.

Standard library + openssl CLI only.
Usage:
  eval "$(python3 tools/bot-token.py)"            # export GH_TOKEN=<token>
  python3 tools/bot-token.py --git-credential get  # git credential helper (tools/bot-setup.sh)
  python3 tools/bot-token.py --token               # raw token, for the gh wrapper only
  python3 tools/bot-token.py --self-test
"""
import base64
import json
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def build_jwt_unsigned(app_id: str, now: int) -> str:
    hdr = b64url(json.dumps({"alg": "RS256", "typ": "JWT"}, separators=(",", ":")).encode())
    pay = b64url(json.dumps({"iat": now - 60, "exp": now + 540, "iss": str(app_id)}, separators=(",", ":")).encode())
    return f"{hdr}.{pay}"


def resolve_app_id() -> str:
    if env_id := os.environ.get("STATOR_BOT_APP_ID", "").strip():
        return env_id
    id_file = Path.home() / ".config/stator/app-id"
    if id_file.is_file():
        return id_file.read_text(encoding="utf-8").strip()
    sys.exit("bot-token: set STATOR_BOT_APP_ID or write it once to ~/.config/stator/app-id")


def resolve_key_path() -> Path:
    raw = os.environ.get("STATOR_BOT_KEY_PATH", "~/.config/stator/stator-bot.pem")
    path = Path(raw).expanduser()
    if not path.is_file():
        sys.exit(f"bot-token: private key not found at {path}")
    return path


CACHE = Path.home() / ".cache/stator/bot-token.json"
REUSE_MARGIN = 600  # seconds of validity a cached token must still have


def cached_token(now: float) -> str:
    try:
        data = json.loads(CACHE.read_text(encoding="utf-8"))
        if data["expires_at"] - now > REUSE_MARGIN:
            return data["token"]
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return ""


def save_token(token: str, expires_at: str) -> None:
    exp = time.mktime(time.strptime(expires_at, "%Y-%m-%dT%H:%M:%SZ")) - time.timezone
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(CACHE, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        json.dump({"token": token, "expires_at": exp}, fh)


def api(path: str, jwt: str, method: str = "GET") -> object:
    req = urllib.request.Request(
        f"https://api.github.com{path}",
        method=method,
        headers={
            "Authorization": f"Bearer {jwt}",
            "Accept": "application/vnd.github+json",
            "User-Agent": "stator-bot-token",
        },
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        return json.load(resp)


def self_test() -> int:
    unsigned = build_jwt_unsigned("123456", 1700000000)
    parts = unsigned.split(".")
    if len(parts) != 2:
        print("bot-token: self-test failed (expected 2 JWT parts)", file=sys.stderr)
        return 1
    pay = json.loads(base64.urlsafe_b64decode(parts[1] + "=="))
    if pay.get("iss") != "123456" or pay.get("exp") - pay.get("iat") != 600:
        print("bot-token: self-test failed (bad payload claims)", file=sys.stderr)
        return 1
    print("bot-token: self-test OK")
    return 0


def mint() -> str:
    if token := cached_token(time.time()):
        return token
    app_id = resolve_app_id()
    key_path = resolve_key_path()
    unsigned = build_jwt_unsigned(app_id, int(time.time()))
    sig_bytes = subprocess.check_output(
        ["openssl", "dgst", "-sha256", "-sign", str(key_path)],
        input=unsigned.encode("ascii"),
    )
    jwt = f"{unsigned}.{b64url(sig_bytes)}"
    installs = api("/app/installations", jwt)
    if not isinstance(installs, list) or not installs:
        sys.exit("bot-token: no installations found for this GitHub App")
    inst_id = installs[0]["id"]
    token_resp = api(f"/app/installations/{inst_id}/access_tokens", jwt, method="POST")
    save_token(token_resp["token"], token_resp["expires_at"])
    return token_resp["token"]


def main() -> int:
    args = sys.argv[1:]
    if args == ["--self-test"]:
        return self_test()
    if args[:1] == ["--git-credential"]:
        # git calls the helper with get, store or erase. Only get returns anything.
        if args[1:] == ["get"]:
            sys.stdin.read()
            print(f"username=x-access-token\npassword={mint()}")
        return 0
    token = mint()
    print(token if args == ["--token"] else f"export GH_TOKEN={token}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
