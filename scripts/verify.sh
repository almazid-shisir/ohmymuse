#!/usr/bin/env bash
# Checks that this computer is ready. The last line is READY, or the number of missing things (exit 1).
# MISS: work cannot start without it. PART: one part does not work, the rest does.
set -uo pipefail
case "${1:-}" in -h|--help) sed -n '2,3s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
export HOME="${HOME:-/home/hatch}"; w="$HOME/workspace"
[ ! -f "$w/bin/rehydrate.sh" ] || source "$w/bin/rehydrate.sh"
bad=0
ok() { echo "  ok    $*"; }
has() { ok "$1 $2"; echo "$1 $2" >> "$versions"; }   # muse.md of each project shows this list
miss() { echo "  MISS  $*"; bad=$((bad+1)); }
part() { echo "  PART  $*"; }
number() { grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' <<<"$1" | sed -n 1p; }

echo "Files that Muse reads in every chat"
words=0
for f in IDENTITY SOUL USER AGENTS TOOLS MEMORY; do
  if [ -f "$HOME/$f.md" ]; then words=$((words + $(wc -w < "$HOME/$f.md"))); else miss "$HOME/$f.md"; fi
done
[ "$words" -le 2500 ] && ok "$words words in total" || part "$words words in total. Move details into ~/memory/topics/, because every chat pays for them."

echo "Skills and library"
for s in beast-build find-docs deep-research-skill-finder bloodwright ohmyrust; do
  [ -f "$w/custom-skills/$s/SKILL.md" ] && [ -f "$w/custom-skills/$s/skill.yaml" ] && ok "$s" || miss "skill $s"
done
[ -f "$w/custom-skills/blood/SKILL.md" ] && ok "blood" || part "the skill blood is missing"
for f in muse.md pstack/skills/poteto-mode/SKILL.md superpowers/test-driven-development/SKILL.md ai-rulebook/agents/common.md gsd/spike.md ralph/prompt.md; do
  [ -s "$w/library/$f" ] || miss "library/$f"
done

echo "Scripts"
for f in ready.sh rehydrate.sh login.sh websites.sh new-project.sh spec.py brief.py firstcheck.py next.py sync.sh keep-going.sh heavy.sh add-tool.sh screen.sh chromium clang; do
  [ -x "$w/bin/$f" ] || miss "$f"
done
[ "$(HEAVY_LOCK="$HOME/.cache/locks/verify.lock" "$w/bin/heavy.sh" echo works 2>&1)" = works ] && ok "scripts run" || miss "heavy.sh does not run"

echo "Tools"
versions="$(mktemp)"
[ -e "$w/.ohmymuse/done" ] || miss "the setup never finished"
for t in git gh jq python3 bun cargo rustc uv ohmyrust; do
  if v="$("$t" --version 2>&1)"; then has "$t" "$(number "$v")"; else miss "$t"; fi
done
for t in cargo uv; do
  p="$(command -v "$t")" || continue
  case "$(readlink -f "$p")" in "$(readlink -f "$HOME")"/*) ;; *) part "$t runs from $p, which a reset can wipe" ;; esac
done
for t in clang blood sccache cargo-nextest ctx7 bloodwright blood-browser playwright chromium; do
  p="$t"; [ "$t" != chromium ] || p="$w/bin/chromium"   # the one that the tests use. This computer can have another one of its own
  if v="$(timeout 20 "$p" --version 2>&1)"; then has "$t" "$(number "$v")"; else part "$t does not run"; fi
done
[ ! -d "$w/.ohmymuse" ] || cp "$versions" "$w/.ohmymuse/versions"; rm -f "$versions"
if [ -d /opt/hatch/bin ]; then
  case ":$PATH:" in *":/opt/hatch/bin:"*"$w/bin"*) ok "Muse's own tools come first in PATH" ;; *) part "Muse's own tools do not come first in PATH" ;; esac
fi

echo
[ "$bad" = 0 ] && echo "READY" || { echo "$bad missing"; exit 1; }
