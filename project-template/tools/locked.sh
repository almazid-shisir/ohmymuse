#!/usr/bin/env bash
# Protects the spec, the acceptance tests and the judge itself.
# Usage: locked.sh <main-ref> <head-ref>
# Exit 0: nothing protected changed, or only the spec changed (prints SPEC-ONLY).
# Exit 3: something protected changed together with code, or the judge changed.
set -euo pipefail
main="${1:?main ref}"; head="${2:?head ref}"
judge=(.github tools)
spec=(SPEC.md REVIEW.md tests/acceptance)

base="$(git merge-base "$main" "$head")"
judge_changed="$(git diff --name-only --no-renames "$base" "$head" -- "${judge[@]}")"
spec_changed="$(git diff --name-only --no-renames "$base" "$head" -- "${spec[@]}")"
all_changed="$(git diff --name-only --no-renames "$base" "$head")"

if [ -n "$judge_changed" ]; then
  echo "RED: the judge was changed. Only the owner may do this:"
  echo "$judge_changed"
  exit 3
fi
[ -n "$spec_changed" ] || exit 0
if [ "$spec_changed" = "$all_changed" ]; then
  echo "SPEC-ONLY"
  exit 0
fi
echo "RED: spec or acceptance tests were changed together with code:"
echo "$spec_changed"
exit 3
