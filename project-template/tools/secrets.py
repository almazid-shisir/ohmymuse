"""Finds keys and passwords in the added lines of a patch. Prints the file and the kind, never the value.

Usage: git diff --cached | python3 -I tools/secrets.py      Exit 1 when it finds something.
It knows common key formats only. A plain password in the code gets past it.
"""
import re
import sys

KINDS = {
    "GitHub token": r"\bgh[pousr]_[A-Za-z0-9]{36}|\bgithub_pat_[A-Za-z0-9_]{50,}",
    "Telegram bot token": r"\b\d{8,10}:AA[A-Za-z0-9_-]{33}\b",
    "private key": r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    "AI service key": r"\bsk-[A-Za-z0-9_-]{32,}",
    "payment key": r"\b[rs]k_live_[A-Za-z0-9]{20,}",
    "Google key": r"\bAIza[A-Za-z0-9_-]{35}",
    "AWS key": r"\b(AKIA|ASIA)[A-Z0-9]{16}\b",
    "Slack token": r"\bxox[abeprs]-[A-Za-z0-9-]{20,}",
}
SECRET_FILE = re.compile(r"(^|/)(\.env(\.(?!example$|sample$)[^/]+)?|id_(rsa|ed25519|ecdsa)|[^/]+\.pem)$")

found, name = set(), "?"
for raw in sys.stdin.buffer:
    line = raw.decode("utf-8", "replace").rstrip()
    if line.startswith("+++ b/"):
        name = line[6:]
        if SECRET_FILE.search(name):
            found.add(f"{name}: file that holds secrets")
    if line.startswith("+"):
        found |= {f"{name}: {kind}" for kind, pattern in KINDS.items() if re.search(pattern, line)}
print("\n".join(sorted(found)), end="\n" if found else "")
sys.exit(1 if found else 0)
