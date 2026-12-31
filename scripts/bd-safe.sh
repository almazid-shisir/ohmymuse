#!/usr/bin/env bash
# Atomic single-writer wrapper for Real Beads (Embedded Dolt).
# Usage: bd-safe.sh <beads subcommand and args>
set -euo pipefail

if ! command -v bd >/dev/null 2>&1; then
  echo "ERROR: 'bd' (beads) not found in PATH. Run: source ~/workspace/bin/rehydrate.sh" >&2
  exit 1
fi

# Walk up from $PWD to find nearest .beads/ unless BEADS_DIR is set or running 'init'
find_beads_root() {
  local dir="$(pwd)"
  while [ "${dir}" != "/" ]; do
    if [ -d "${dir}/.beads" ]; then
      printf '%s\n' "${dir}/.beads"
      return 0
    fi
    dir="$(dirname "${dir}")"
  done
  return 1
}

if [ -n "${BEADS_DIR:-}" ]; then
  BEADS_ROOT="${BEADS_DIR}"
elif [ "${1:-}" = "init" ]; then
  BEADS_ROOT="$(pwd)/.beads"
elif found="$(find_beads_root)"; then
  BEADS_ROOT="${found}"
else
  BEADS_ROOT="$(pwd)/.beads"
fi

mkdir -p "${BEADS_ROOT}"
LOCK_FILE="${BEADS_ROOT}/bd.lock"

exec flock -w 60 "${LOCK_FILE}" env BEADS_DIR="${BEADS_ROOT}" bd "$@"
