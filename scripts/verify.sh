#!/usr/bin/env bash
# Checks that the kit is installed and usable. Exit 1 when something it needs is missing.
set -uo pipefail
export HOME="${HOME:-/home/hatch}"
[ ! -f "$HOME/workspace/bin/rehydrate.sh" ] || source "$HOME/workspace/bin/rehydrate.sh"
bad=0
ok() { echo "  ok    $*"; }
miss() { echo "  MISS  $*"; bad=$((bad+1)); }
warn() { echo "  warn  $*"; }

echo "Native files"
words=0
for f in IDENTITY SOUL USER AGENTS TOOLS MEMORY; do
  if [ -f "$HOME/$f.md" ]; then words=$((words + $(wc -w < "$HOME/$f.md"))); else miss "$HOME/$f.md"; fi
done
if [ "$words" -le 1500 ]; then ok "$words words in total"; else warn "$words words in total. Muse reads these in every chat, so keep them short."; fi

echo "Skills"
n=0
for s in beast-build swarm arena interrogate test-driven-development systematic-debugging; do
  if [ -f "$HOME/workspace/custom-skills/$s/SKILL.md" ] && [ -f "$HOME/workspace/custom-skills/$s/skill.yaml" ]; then n=$((n+1)); else miss "$s"; fi
done
ok "$n core skills"

echo "Helpers"
for f in rehydrate.sh ready.sh heavy.sh lock.sh new-project.sh worktree-audit.sh; do
  [ -x "$HOME/workspace/bin/$f" ] && ok "$f" || miss "$f"
done
[ "$(HEAVY_LOCK="$HOME/.cache/locks/verify.lock" "$HOME/workspace/bin/heavy.sh" echo works 2>&1)" = works ] && ok "heavy.sh runs" || miss "heavy.sh does not run"

echo "Tools"
[ -e "$HOME/workspace/.ohmymuse/done" ] || miss "setup never finished"
for t in git gh jq cargo rustc uv bun; do
  if v="$("$t" --version 2>&1)"; then ok "$t $(grep -oE '[0-9]+\.[0-9.]+' <<<"$v" | head -1)"; else miss "$t"; fi
done
for t in sccache ruff cargo-nextest cargo-mutants ohmyrust; do command -v "$t" >/dev/null && ok "$t" || warn "$t is missing (optional)"; done
for t in cargo uv; do
  p="$(command -v "$t")" || continue
  case "$(readlink -f "$p")" in "$(readlink -f "$HOME")"/*) ;; *) warn "$t runs from $p, which a reset can wipe" ;; esac
done
if [ -d /opt/hatch/bin ]; then
  case ":$PATH:" in *":/opt/hatch/bin:"*"$HOME/workspace/pixi-global"*) ok "Muse's own tools come first in PATH" ;; *) warn "Muse's own tools do not come first in PATH" ;; esac
fi

echo
[ "$bad" = 0 ] && echo "READY" || { echo "$bad missing"; exit 1; }
