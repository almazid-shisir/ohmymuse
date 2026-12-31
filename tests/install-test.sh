#!/usr/bin/env bash
# Installs the kit into an empty home, runs it again, and checks that Muse's memory survives.
# Words after the name go to bootstrap.sh, such as --light or --tested-versions.
set -euo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; export HOME="$box" SCCACHE_SERVER_PORT=4327
# The build cache runs a background server. Stop ours, or it outlives the folder it writes to.
trap '"$box/workspace/pixi-global/.pixi/envs/default/bin/sccache" --stop-server >/dev/null 2>&1; rm -rf "$box"' EXIT
mkdir -p "$HOME/workspace/ohmymuse"; (cd "$kit" && git ls-files -co --exclude-standard -z | xargs -0 tar -cf - --ignore-failed-read 2>/dev/null) | tar -xf - -C "$HOME/workspace/ohmymuse"
kit="$HOME/workspace/ohmymuse"
unset CARGO_HOME RUSTUP_HOME PIXI_HOME
# A new Muse has no Rust, so hide any Rust this machine already has.
while cargo="$(command -v cargo)"; do
  drop="$(dirname "$cargo")"
  PATH="$(tr ':' '\n' <<<"$PATH" | grep -vxF -- "$drop" | paste -sd:)"
  hash -r
done
printf '# MEMORY.md\n\n## Facts\n- The shop opens at nine.\n' > "$HOME/MEMORY.md"
printf '# USER.md\n\n- **Name:** Ada\n' > "$HOME/USER.md"
printf 'old soul\n' > "$HOME/SOUL.md"
printf '# AGENTS.md\n\n## Conventions\n- My own rule about parcels.\n' > "$HOME/AGENTS.md"
printf '# Tools & Persistent Environment (v4 Full-Stack)\nold kit text\n' > "$HOME/TOOLS.md"
mkdir -p "$HOME/hooks/definitions" "$HOME/config"; echo mine > "$HOME/hooks/definitions/a.json"; echo mine > "$HOME/config/home.yaml"
theirs() { find "$HOME/hooks" "$HOME/config" -printf '%p %T@ %s\n' | sort | cksum; }
# shellcheck disable=SC2034  # read in a check below
before="$(theirs)"
mkdir -p "$HOME/workspace/custom-skills/unslop" "$HOME/workspace/custom-skills/my-own"
touch "$HOME/workspace/custom-skills/unslop/SKILL.md" "$HOME/workspace/custom-skills/my-own/SKILL.md"

# A stand-in for the login says which links it could show. The real one is tested in login-test.sh.
printf '#!/bin/sh\necho "links: GitHub$(command -v ctx7 >/dev/null && echo ", Context7")"\n' > "$kit/scripts/login.sh"
bash "$kit/scripts/bootstrap.sh" "$@" | tee "$box/first.log"
echo "- Learned after setup." >> "$HOME/MEMORY.md"; echo "- Call me captain." >> "$HOME/SOUL.md"
echo "- A new line of the kit." >> "$kit/native-files/IDENTITY.md"
start=$SECONDS; bash "$kit/scripts/bootstrap.sh" --no-login "$@" >/dev/null; second=$((SECONDS - start))

fails=0; check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=1; fi; }
check "both links are shown to the user" 'grep "^links:" "$box/first.log" | tail -1 | grep -q "$([[ " $* " == *" --light "* ]] && echo GitHub || echo Context7)"'
check "old memory kept"            'grep -q "opens at nine" "$HOME/MEMORY.md"'
check "new memory kept"            'grep -q "Learned after" "$HOME/MEMORY.md"'
check "kit lines added once"       '[ "$(grep -c "Claude writes the spec" "$HOME/MEMORY.md")" = 1 ]'
check "nobody is asked for a name twice" '[ "$(grep -c "Name:" "$HOME/USER.md")" = 1 ] && grep -q "Ada" "$HOME/USER.md" && grep -q "mostly in Rust" "$HOME/USER.md"'
check "old soul is in the backup"  'grep -rq "old soul" "$HOME/workspace/backups/"'
check "a soul the user changed stays" 'grep -q "Call me captain" "$HOME/SOUL.md"'
check "an unchanged file gets the kit's new version" 'grep -q "A new line of the kit" "$HOME/IDENTITY.md"'
check "own rule kept, once"        '[ "$(grep -c "rule about parcels" "$HOME/AGENTS.md")" = 1 ] && [ "$(grep -c "ohmymuse start" "$HOME/AGENTS.md")" = 1 ]'
check "v4 text replaced"           '! grep -q "old kit text" "$HOME/TOOLS.md" && grep -q "ohmymuse start" "$HOME/TOOLS.md"'
check "hooks and config untouched" '[ "$(theirs)" = "$before" ]'
check "own skill kept"             '[ -f "$HOME/workspace/custom-skills/my-own/SKILL.md" ]'
check "v4 skill moved to backup"   '[ ! -e "$HOME/workspace/custom-skills/unslop" ] && ls -d "$HOME"/workspace/backups/*/workspace/custom-skills/unslop >/dev/null'
check "the second run is quick ($second s)" '[ "$second" -lt 60 ]'
check "a new project works"        'bash "$HOME/workspace/bin/new-project.sh" shop rust python --local >/dev/null'
check "its first line for every chat" '[ "$(bash "$HOME/workspace/bin/ready.sh" | tail -1)" = READY ]'
"$HOME/workspace/bin/sync.sh" stop
exit $fails
