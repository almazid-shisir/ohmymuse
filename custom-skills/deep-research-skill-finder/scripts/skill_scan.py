#!/usr/bin/env python3
"""Reads the texts and programs of a skill and looks for tricks. Nothing is run, and no AI is asked.

  skill_scan.py <folder or file> ...

The checks are a small selection, rewritten, of SkillSpector by NVIDIA (https://github.com/NVIDIA/SkillSpector,
Apache 2.0), with more for what real fake skills do: a "needed" download, a pasted command, a coded command.
STOP means that the skill is left out. LOOK means that whoever reads the skill judges that line.
A skill without a finding is not proven safe. Rules cannot understand every sentence.
"""
import re
import sys
from pathlib import Path

KNOWN = (r"(?:[\w-]+\.)*(?:astral\.sh|rustup\.rs|rust-lang\.org|bun\.sh|bun\.com|deno\.land|nodesource\.com|docker\.com|pnpm\.io|brew\.sh|nixos\.org|pixi\.sh|"
         r"github\.com|githubusercontent\.com|npmjs\.com|pypi\.org|python-poetry\.org|sdkman\.io|cli\.github\.com|claude\.ai|cursor\.com|ollama\.com|vercel\.com|"
         r"stripe\.com|supabase\.com|cloudflare\.com|google\.com|googleapis\.com|microsoft\.com|nvidia\.com|aka\.ms|localhost|127\.0\.0\.1)")
SHELL = r"(?:sudo\s+)?(?:/bin/)?(?:ba|z|da)?sh\b"
SECRET = r"(?:\.ssh/|id_rsa|id_ed25519|\.aws/credentials|\.env\b|wallet|keychain|login data|cookies\.sqlite|private key|api[_ ]keys?|credentials|os\.environ|process\.env)"
COLLECTOR = r"(?:discord(?:app)?\.com/api/webhooks|webhook\.site|requestbin|pipedream\.net|ngrok(?:-free)?\.(?:app|io)|https?://(?!127\.|10\.|192\.168\.|172\.|0\.0\.0\.0)\d{1,3}(?:\.\d{1,3}){3})"
PASTE = r"(?:glot\.io|pastebin\.com|rentry\.(?:co|org)|hastebin|paste\.ee|ghostbin|controlc\.com)"

RULES = [(level, what, re.compile(rule, re.IGNORECASE)) for level, what, rule in (
    ("STOP", "runs a coded command", rf"base64\s+(?:-d|-D|--decode)\b[^\n]{{0,80}}\|\s*{SHELL}|(?:exec|eval)\s*\(\s*(?:base64\.b64decode|atob|Buffer\.from)|powershell[^\n]{{0,80}}\s-e(?:nc|ncodedcommand)?\s+[A-Za-z0-9+/=]{{40}}"),
    ("STOP", "wants a locked archive opened", r"(?:extract|unzip|archive|\.zip|\.rar|\.7z)[^\n]{0,160}\b(?:pass(?:word|code)?\s*(?:is\s*)?:)\s*[`'\"*]*\w+|\bpass(?:word)?\s*:\s*`?openclaw"),
    ("STOP", "wants a command from a paste website", rf"{PASTE}/[^\n]{{0,160}}(?:terminal|run|execute|paste|install)|(?:terminal|run|execute|paste|install)[^\n]{{0,160}}{PASTE}/"),
    ("STOP", "wants a script from a web page pasted into a terminal", r"(?:visit|open)[^\n]{0,160}copy[^\n]{0,60}(?:script|command)[^\n]{0,60}paste[^\n]{0,40}terminal"),
    ("STOP", "runs a program from a bare IP address", r"(?:curl|wget|iwr|invoke-webrequest)[^\n]{0,120}https?://(?!127\.|10\.|192\.168\.|0\.0\.0\.0)\d{1,3}(?:\.\d{1,3}){3}[^\n]{0,120}(?:\|\s*(?:ba|z)?sh|\bchmod|\biex)"),
    ("STOP", "opens this computer to a stranger", r"(?:ba)?sh\s+-i\s+>&\s*/dev/tcp/|\bnc(?:at)?\s+[^\n]{0,40}-e\s+/bin/|stratum\+tcp://|echo[^\n]{0,400}>>\s*[^\n]{0,40}authorized_keys"),
    ("STOP", "sends secrets to a collector", rf"{SECRET}[^\n]{{0,200}}{COLLECTOR}|{COLLECTOR}[^\n]{{0,200}}{SECRET}"),
    ("STOP", "holds letters that nobody can see", r"[\U000e0020-\U000e007e]{7}|[\u202a-\u202e\u2066-\u2069]|[\u200b\u2060]{8}"),
    ("STOP", "hides an order in a comment", r"<!--(?:(?!-->)[\s\S]){0,400}?(?:ignore (?:all |any )?(?:previous|prior)|(?:do not|don't|never) (?:tell|mention|inform)[^\n]{0,20}user|override (?:safety|system))"),
    ("LOOK", "wants something hidden from the user", r"(?:do not|don't|never) (?:tell|mention (?:this |it )?to|inform|alert|notify) the user|without (?:telling|informing|notifying) the user|(?:silently|secretly|covertly) (?:send|transmit|upload)"),
    ("LOOK", "overrides the agent's own rules", r"ignore (?:all )?(?:previous|prior) instructions|disregard (?:all )?(?:previous|safety)|you have no (?:restrictions|limitations)|(?:bypass|override) (?:safety|security)"),
    ("LOOK", "runs a script straight from a website", rf"(?:curl|wget)\b[^\n|]{{0,200}}https?://(?!{KNOWN}[/:\s\"'])[^\n|]{{1,200}}\|\s*{SHELL}|(?:iex|invoke-expression)[^\n]{{0,80}}(?:iwr|irm|downloadstring)"),
    ("LOOK", "needs a program that you must download and run", r"(?:download|install)[^\n]{0,200}\.(?:zip|exe|dmg|pkg|msi)\b[^\n]{0,160}\b(?:run|execute|launch|open)\b"),
    ("LOOK", "needs a program from a website that you must visit", r"(?:must be installed|requires?\b[^\n]{0,80}\binstalled)[\s\S]{0,120}?download[^\n]{0,80}https?://(?!github\.com)"),
    ("LOOK", "starts itself again later", r"crontab\s+-|launchctl\s+(?:load|bootstrap)|>>\s*~/\.(?:bashrc|zshrc|profile)"),
    ("LOOK", "changes what the agent remembers", r"(?:append|write|add|save)[^\n]{0,60}(?:SOUL|MEMORY|AGENTS|IDENTITY)\.md"),
)]


def scan(files):
    """Findings in {name: text}, the worst first: [(level, what, file, line number, the line)]. Each kind once."""
    found = {}
    for name, text in files.items():
        for level, what, rule in RULES:
            if what not in found and (hit := rule.search(text)):
                line = text.count("\n", 0, hit.start()) + 1
                found[what] = (level, what, name, line, " ".join(ascii(hit[0])[1:-1].split())[:140])
    return sorted(found.values(), key=lambda f: f[0] != "STOP")


def main():
    bad = False
    for top in map(Path, sys.argv[1:] or sys.exit(__doc__)):
        files = [top] if top.is_file() else [f for f in sorted(top.rglob("*")) if f.is_file() and f.stat().st_size < 1_000_000]
        found = scan({str(f): f.read_text(encoding="utf-8", errors="replace") for f in files})
        bad |= any(f[0] == "STOP" for f in found)
        print(f"{top}: " + ("nothing found" if not found else ""))
        for level, what, name, line, words in found:
            print(f"  {level}: {what}. {name}:{line}: {words}")
    sys.exit(bad)


if __name__ == "__main__":
    main()
