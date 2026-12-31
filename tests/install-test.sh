#!/usr/bin/env bash
# Installs the kit into an empty home, runs it again, and checks that Muse's memory survives.
set -euo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; export HOME="$box" SCCACHE_SERVER_PORT=4327
# The build cache runs a background server. Stop ours, or it outlives the folder it writes to.
trap '"$box/workspace/pixi-global/.pixi/envs/default/bin/sccache" --stop-server >/dev/null 2>&1; rm -rf "$box"' EXIT
mkdir -p "$HOME/workspace"; cp -R "$kit" "$HOME/workspace/ohmymuse"; kit="$HOME/workspace/ohmymuse"
unset CARGO_HOME RUSTUP_HOME PIXI_HOME
# A new Muse has no Rust, so hide any Rust this machine already has.
while cargo="$(command -v cargo)"; do
  drop="$(dirname "$cargo")"
  PATH="$(tr ':' '\n' <<<"$PATH" | grep -vxF -- "$drop" | paste -sd:)"
  hash -r
done
printf '# MEMORY.md\n\n## Facts\n- The shop opens at nine.\n' > "$HOME/MEMORY.md"
printf 'old soul\n' > "$HOME/SOUL.md"
mkdir -p "$HOME/workspace/custom-skills/unslop" "$HOME/workspace/custom-skills/my-own"
touch "$HOME/workspace/custom-skills/unslop/SKILL.md" "$HOME/workspace/custom-skills/my-own/SKILL.md"

bash "$kit/scripts/bootstrap.sh" "$@"
echo "- Learned after setup." >> "$HOME/MEMORY.md"
bash "$kit/scripts/bootstrap.sh" --skip-cargo-tools >/dev/null

fails=0; check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=1; fi; }
check "old memory kept"            'grep -q "opens at nine" "$HOME/MEMORY.md"'
check "new memory kept"            'grep -q "Learned after" "$HOME/MEMORY.md"'
check "kit lines added once"       '[ "$(grep -c "Claude writes the spec" "$HOME/MEMORY.md")" = 1 ]'
check "old soul is in the backup"  'grep -rq "old soul" "$HOME/workspace/backups/"'
check "own skill kept"              '[ -f "$HOME/workspace/custom-skills/my-own/SKILL.md" ]'
check "v4 skill moved to backup"   '[ ! -e "$HOME/workspace/custom-skills/unslop" ] && ls -d "$HOME"/workspace/backups/*/workspace/custom-skills/unslop >/dev/null'
check "second run made no backup"  '[ "$(ls "$HOME/workspace/backups" | wc -l)" = 1 ]'
check "new project works"          'bash "$HOME/workspace/bin/new-project.sh" shop rust python >/dev/null'
exit $fails
