#!/usr/bin/env bash
# The last word on a pull request. judge.yml runs the copy in main, never code from the pull request.
# Needs SHA, RESULT, RUN and URL of the Gate run, GITHUB_REPOSITORY and GH_TOKEN.
#
# Reports "judge" for a pull request into main, where every acceptance test ran, and "judge-part"
# for one into a build branch. Main asks for "judge", so a part's green can never open main.
set -euo pipefail
state=failure
job="$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$RUN/jobs" --jq '.jobs[0].name // ""')"
case "$job" in "gate into main") context=judge ;; "gate into "?*) context=judge-part ;; *) context=judge; RESULT="unknown gate" ;; esac

if out="$(bash tools/locked.sh origin/main "$SHA")"; then
  if [ "$RESULT" = success ]; then
    state=success; text="All tests passed. Spec and judge untouched."
    [ "$out" != SPEC-ONLY ] || text="Spec change only. The owner must read it."
  else
    text="Gate result: $RESULT"
  fi
else
  echo "$out"; text="Protected files were changed."
fi
gh api "repos/$GITHUB_REPOSITORY/statuses/$SHA" -f state="$state" -f context="$context" -f description="$text" -f target_url="$URL"
echo "$context $state: $text"
