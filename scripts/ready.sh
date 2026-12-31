#!/usr/bin/env bash
# Run this at the start of every chat and every scheduled run, and after any disconnect.
# It checks the environment in the home folder, repairs it, brings lost projects back from GitHub,
# keeps the live save running and says what is unfinished. The last line is READY or NOT READY.
set -uo pipefail
case "${1:-}" in -h|--help) sed -n '2,4s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
export HOME="${HOME:-/home/hatch}"
w="$HOME/workspace"; bin="$w/bin"; state="$w/.ohmymuse"; log="$state/ready.log"
mkdir -p "$state"
find "$w/.tmp" -mindepth 1 -maxdepth 1 -mtime +3 -exec rm -rf {} + 2>/dev/null || true   # this folder of temporary files survives a reset, so it would only grow

sound=1; "$bin/verify.sh" > "$log" 2>&1 || sound=0
parts="$(grep PART "$log" || true)"; today="$(date +%F)"
# A missing part, such as a browser, is tried again once a day. A missing core is repaired at once.
if [ "$sound" = 0 ] || { [ -n "$parts" ] && [ "$(cat "$state/tried" 2>/dev/null)" != "$today" ]; }; then
  grep -E 'MISS|PART' "$log"
  kit="$(cat "$state/kit" 2>/dev/null || echo "$w/ohmymuse")"
  if [ ! -f "$kit/scripts/bootstrap.sh" ]; then
    echo "NOT READY: the kit is missing. Clone https://github.com/almazid-shisir/ohmymuse into ~/workspace/ohmymuse and run this again."
    exit 1
  fi
  # A setup that never finished runs in full. A finished one gets back only what is missing.
  args=(--no-login); [ ! -e "$state/done" ] || args+=(--repair)
  echo "Repairing. This can take a few minutes."; echo "$today" > "$state/tried"
  if ! bash "$kit/scripts/bootstrap.sh" "${args[@]}" > "$log" 2>&1 && [ "$sound" = 0 ]; then
    tail -20 "$log"; echo "NOT READY: the repair failed. Full log: $log"; exit 1
  fi
  grep PART "$log" || true
fi

"$bin/login.sh" status 2>/dev/null | grep -E '^GitHub: (not|waiting)' || true
"$bin/sync.sh" start || true      # the live save, about once a minute
"$bin/sync.sh" lost || true       # projects that are on GitHub and no longer here
for d in "$w"/projects/*/; do
  [ -e "$d/.git" ] || continue
  # A fresh clone does not bring its git hooks along, so turn them on. A project's own setting stays.
  if [ -d "$d/tools/hooks" ] && ! git -C "$d" config core.hooksPath >/dev/null; then git -C "$d" config core.hooksPath tools/hooks; fi
  [ ! -f "$d/SPEC.md" ] || "$bin/next.py" --short "$d" 2>/dev/null || true
done
echo READY
