#!/usr/bin/env bash
# Proves that heavy.sh runs one job at a time and does not lock itself.
set -uo pipefail
h="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/heavy.sh"
box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT; export HEAVY_LOCK="$box/lock"
fails=0; check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: got $2, wanted $3"; fails=1; fi; }

for _ in 1 2 3; do bash "$h" sh -c "echo in >> $box/log; sleep 0.4; echo out >> $box/log" & done; wait
check "three jobs never overlap" "$(tr '\n' ' ' < "$box/log")" "in out in out in out "
check "a job inside a job runs" "$(timeout 5 bash "$h" bash "$h" echo yes)" yes
bash "$h" sh -c 'exit 7'; check "exit code is passed on" $? 7
bash "$h" sh -c 'setsid sleep 15 >/dev/null 2>&1 &'
check "a background server does not hold the queue" "$(HEAVY_WAIT=3 bash "$h" echo yes 2>&1)" yes
bash "$h" sleep 3 & sleep 0.5
HEAVY_WAIT=1 bash "$h" true 2>/dev/null; check "waiting ends with code 75" $? 75
wait; exit $fails
