#!/usr/bin/env bash
# The script of the Muse hook "ohmymuse-keep-going". Muse runs it once a minute.
# It keeps the live save running, and wakes an agent when a build stands still although a step can be done.
# While agents work it stays silent. Between two wake-ups are 20 minutes, and an hour after three in a row.
set -euo pipefail
source "$HATCH_HOOK_RUNTIME"
bin="$HOME/workspace/bin"
state="${HATCH_HOOK_STATE_DIR:-$HOME/hooks/state/ohmymuse-keep-going}"; mkdir -p "$state"

"$bin/sync.sh" start >/dev/null 2>&1 || true
text=""
for d in "$HOME"/workspace/projects/*/; do
  rc=0; out="$(timeout 120 "$bin/next.py" --wake "$(basename "$d")" 2>/dev/null)" || rc=$?
  [ "$rc" != 10 ] || text+="$out"$'\n'
done
now="$(date +%s)"; last="$(cat "$state/last" 2>/dev/null || echo 0)"; tries="$(cat "$state/tries" 2>/dev/null || echo 0)"
pause=1200; [ "$tries" -lt 3 ] || pause=3600

if [ -z "$text" ]; then
  rm -f "$state/tries"; silent "every build is at work, finished or waiting for the user" '{}'
elif [ $((now - last)) -lt "$pause" ]; then
  silent "an agent was woken up a short time ago" '{}'
else
  if [ "${HATCH_HOOK_DRY_RUN:-0}" != 1 ]; then echo "$now" > "$state/last"; echo $((tries + 1)) > "$state/tries"; fi
  wake "a build stands still" "$(jq -nc --arg next "$text" '{next: $next}')"
fi
