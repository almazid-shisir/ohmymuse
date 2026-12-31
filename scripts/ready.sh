#!/usr/bin/env bash
# Run this at the start of every chat and after any disconnect.
# Checks the environment in the home folder, repairs it if needed, and lists unfinished work.
set -uo pipefail
export HOME="${HOME:-/home/hatch}"
bin="$HOME/workspace/bin"; state="$HOME/workspace/.ohmymuse"; log="$state/ready.log"
mkdir -p "$state"

if ! "$bin/verify.sh" > "$log" 2>&1; then
  grep MISS "$log"
  kit="$(cat "$state/kit" 2>/dev/null || echo "$HOME/workspace/ohmymuse")"
  if [ ! -f "$kit/scripts/bootstrap.sh" ]; then
    echo "NOT READY: the kit is missing. Clone https://github.com/almazid-shisir/ohmymuse into ~/workspace/ohmymuse and run this again."
    exit 1
  fi
  # A setup that never finished runs in full. A finished one gets back only what is missing.
  args=(); [ ! -e "$state/done" ] || args=(--repair)
  echo "Repairing. This can take a few minutes."
  if ! bash "$kit/scripts/bootstrap.sh" "${args[@]}" > "$log" 2>&1; then
    tail -20 "$log"; echo "NOT READY: the repair failed. Full log: $log"; exit 1
  fi
fi

for d in "$HOME"/workspace/projects/*/; do
  [ -e "$d/.git" ] || continue
  # A fresh clone does not bring its git hooks along, so turn them on. A project's own setting stays.
  if [ -d "$d/tools/hooks" ] && ! git -C "$d" config core.hooksPath >/dev/null; then git -C "$d" config core.hooksPath tools/hooks; fi
  trees=$(( $(git -C "$d" worktree list 2>/dev/null | wc -l) - 1 ))
  dirty="$(git -C "$d" status --porcelain 2>/dev/null | wc -l)"
  [ "$trees" -le 0 ] && [ "$dirty" -eq 0 ] || echo "Unfinished: $(basename "$d") ($trees open worktrees, $dirty uncommitted files)"
done
echo READY
