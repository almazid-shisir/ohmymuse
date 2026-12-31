#!/usr/bin/env bash
# Runs one heavy command at a time across all agents. Others wait their turn.
# Usage: heavy.sh <command> [args...]      HEAVY_WAIT=<seconds> changes the wait (default 1800).
set -euo pipefail
[ "$#" -gt 0 ] || { echo "usage: heavy.sh <command> [args...]" >&2; exit 2; }

# Already inside a heavy job: run directly, or it would wait for itself forever.
[ -z "${HEAVY_ACTIVE:-}" ] || exec "$@"

lock="${HEAVY_LOCK:-$HOME/.cache/locks/heavy.lock}"
mkdir -p "$(dirname "$lock")"
export HEAVY_ACTIVE=1
# -o keeps background servers (such as sccache) from holding the lock after the job ends.
rc=0
flock -o -E 75 -w "${HEAVY_WAIT:-1800}" "$lock" "$@" || rc=$?
[ "$rc" -ne 75 ] || echo "heavy.sh: another heavy job is still running, gave up waiting (exit 75)" >&2
exit "$rc"
