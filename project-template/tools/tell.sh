#!/usr/bin/env bash
# Runs one step of gate.yml with a time limit, and says why it failed in a note of the run.
# Muse reads these notes with its normal login. The logs lie on another website, which it may not be allowed to open.
# A run that GitHub itself stops counts as cancelled, and then nobody is told that it is red.
# Usage: tools/tell.sh <minutes> <command> [args...]
set -uo pipefail
minutes="${1:?how many minutes}"; shift
log="$(mktemp)"; rc=0
timeout -k 30 "${minutes}m" "$@" > >(tee "$log") 2>&1 || rc=$?
[ "$rc" != 0 ] || exit 0
sleep 1   # until tee has written the last lines
[ "$rc" != 124 ] || echo "RED: stopped after $minutes minutes. Something waits for what never comes." | tee -a "$log"
text="$(tail -n 60 "$log" | tail -c 3600)"   # a note can have 4,096 characters
text="${text//'%'/%25}"; text="${text//$'\r'/}"; echo "::error::${text//$'\n'/%0A}"
exit "$rc"
