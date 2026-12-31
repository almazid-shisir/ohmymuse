#!/usr/bin/env bash
# Locks the main branch on GitHub, and proves that the lock holds.
# Usage: lock.sh status [owner/repo]              is main locked?
#        lock.sh on [owner/repo] [--approval]     lock it. Needs a login that is an admin of the repository.
#                                                 --approval: for when Muse has its own GitHub account that is
#                                                 not an admin. Its pull requests then need the owner's approval.
#        lock.sh test                             break a test on purpose and check that GitHub refuses it
# Run it inside the project, or name the repository.
set -euo pipefail
export HOME="${HOME:-/home/hatch}"
[ ! -f "$HOME/workspace/bin/rehydrate.sh" ] || source "$HOME/workspace/bin/rehydrate.sh"
name="main lock (ohmymuse)"
actions=15368   # the GitHub Actions app. Anyone who can push may set a status called "judge", so the source counts too.

die() { echo "$*" >&2; exit 1; }
cmd="${1:-}"; shift || true
break_test() { # adds a test that must fail
  case "$1" in
    python) printf 'def test_lock_test_must_fail() -> None:\n    assert 1 == 2\n' > python/tests/test_lock.py ;;
    rust)   for d in rust/crates/*/; do break; done; mkdir -p "$d/tests"
            printf '#[test]\nfn lock_test_must_fail() {\n    assert_eq!(1, 2);\n}\n' > "$d/tests/lock_test.rs" ;;
    blood)  printf '\ntest "lock_test_must_fail" {\n    assert 1 == 2\n}\n' >> "$(git ls-files 'blood/*.blood' | grep -v -e package -e workspace | sed -n 1p)" ;;
    web)    printf 'import { expect, test } from "bun:test";\n\ntest("lock_test_must_fail", () => {\n  expect(1).toBe(2);\n});\n' > web/src/lock.test.ts ;;
  esac
}
[ "$cmd" != break ] || { break_test "$1"; exit; }   # used by tests/kit-test.sh
repo=""; approvals=0
for a in "$@"; do case "$a" in --approval) approvals=1 ;; */*) repo="$a" ;; *) die "unknown: $a" ;; esac; done
[ -n "$repo" ] || repo="$(git remote get-url origin 2>/dev/null | sed -E 's#^.*[/:]([^/:]+/[^/]+)$#\1#; s#\.git$##' || true)"
[ -n "$repo" ] || die "Run this inside a project that is on GitHub, or name the repository: owner/repo"

locked() { # prints what is missing. Prints nothing when main is locked.
  gh api "repos/$repo/rules/branches/main" | jq -r --argjson app "$actions" '
    [.[].type] as $have
    | (("pull_request","deletion","non_fast_forward") | select(. as $t | $have | index($t) | not)),
      (if any(.[]; .type == "required_status_checks" and any(.parameters.required_status_checks[]; .context == "judge" and .integration_id == $app))
       then empty else "judge from GitHub Actions" end)'
}

case "$cmd" in
status)
  missing="$(locked)" || die "NOT LOCKED: cannot read the rules of $repo"
  [ -z "$missing" ] || die "NOT LOCKED: main of $repo lacks: ${missing//$'\n'/, }"
  echo "LOCKED: main of $repo takes only pull requests that the judge passed."
  if [ "$(gh api "repos/$repo" --jq .permissions.admin)" = true ]; then
    echo "note: this login is an admin, so it can also take the lock off. A separate GitHub account for Muse closes that gap."
  fi
  ;;
on)
  # Actor 5 is the admin role. With --approval the owner can still merge a pull request of their own.
  body="$(jq -n --arg name "$name" --argjson app "$actions" --argjson n "$approvals" '{
    name: $name, target: "branch", enforcement: "active", bypass_actors: (if $n > 0 then [{actor_id: 5, actor_type: "RepositoryRole", bypass_mode: "pull_request"}] else [] end),
    conditions: {ref_name: {include: ["refs/heads/main"], exclude: []}},
    rules: [{type: "deletion"}, {type: "non_fast_forward"},
      {type: "pull_request", parameters: {required_approving_review_count: $n, dismiss_stale_reviews_on_push: true,
        require_code_owner_review: false, require_last_push_approval: ($n > 0), required_review_thread_resolution: false}},
      {type: "required_status_checks", parameters: {strict_required_status_checks_policy: true,
        required_status_checks: [{context: "judge", integration_id: $app}]}}]}')"
  if ! out="$(gh api "repos/$repo/rulesets" 2>&1)"; then
    [[ "$out" != *Upgrade* ]] || die "NOT LOCKED: GitHub Free cannot lock a private repository. Make it public or use GitHub Pro. Until then nothing stops a red merge."
    die "NOT LOCKED: $out"
  fi
  id="$(jq -r --arg name "$name" '.[] | select(.name == $name) | .id' <<<"$out" | head -1)"
  if [ -n "$id" ]; then set -- -X PUT "repos/$repo/rulesets/$id"; else set -- -X POST "repos/$repo/rulesets"; fi
  out="$(gh api "$@" --input - <<<"$body" 2>&1)" || die "NOT LOCKED: this login may not change the settings of $repo. The owner has to run it. GitHub said: $out"
  exec "${BASH_SOURCE[0]}" status "$repo"
  ;;
test)
  top="$(git rev-parse --show-toplevel)"; cd "$top"
  git fetch -q origin main
  branch="lock-test/$(date +%s)"; tree="$top/.worktrees/lock-test"; pr=""
  cleanup() {
    [ -z "$pr" ] || gh api -X PATCH "repos/$repo/pulls/$pr" -f state=closed >/dev/null || echo "Close pull request $pr by hand." >&2
    cd "$top"; git push -q origin --delete "$branch" 2>/dev/null || true
    git worktree remove --force "$tree" 2>/dev/null || true; git branch -qD "$branch" 2>/dev/null || true
  }
  trap cleanup EXIT
  git worktree add -q -b "$branch" "$tree" origin/main; cd "$tree"
  for stack in python rust web blood ""; do [ -z "$stack" ] || [ ! -d "$stack" ] || break; done
  [ -n "$stack" ] || die "No python, rust, web or blood folder found, so there is no test to break."
  break_test "$stack"
  git add -A; git commit -qm "test: a broken test, to see the lock hold"; git push -q origin "$branch"; sha="$(git rev-parse HEAD)"
  pr="$(gh api "repos/$repo/pulls" -f title="Lock test. Do not merge." -f head="$branch" -f base=main \
    -f body=$'Verified: nothing, this must stay red.\n\nNot verified: nothing' --jq .number)"
  echo "Opened pull request $pr with a broken test. Waiting for GitHub, up to 15 minutes."
  state=""
  for _ in $(seq "${LOCK_TEST_TRIES:-90}"); do
    state="$(gh api "repos/$repo/commits/$sha/status" --jq '[.statuses[] | select(.context == "judge")][0].state // ""')"
    [ -z "$state" ] || break
    sleep "${LOCK_TEST_PAUSE:-10}"
  done
  merge="$(gh api "repos/$repo/pulls/$pr" --jq .mergeable_state)"
  [ -n "$state" ] || die "LOCK FAILED: the judge never answered. Is .github/workflows/judge.yml in main, and are Actions on?"
  [ "$state" = failure ] || die "LOCK FAILED: the judge said $state to a broken test."
  [ "$merge" = blocked ] || die "LOCK FAILED: the judge is red, but GitHub would still merge it ($merge). Run: lock.sh on"
  run="$(gh api "repos/$repo/actions/runs?head_sha=$sha&event=pull_request" --jq '[.workflow_runs[] | select(.path == ".github/workflows/gate.yml")][0].id')"
  job="$(gh api "repos/$repo/actions/runs/$run/jobs" --jq '.jobs[0].id')"
  log="$(gh api "repos/$repo/actions/jobs/$job/logs")"
  [[ "$log" == *lock_test_must_fail* ]] || die "LOCK UNSURE: GitHub is red, but not because of the broken test. Read the log of run $run."
  echo "LOCK WORKS: GitHub ran the broken test, went red and refuses the merge."
  ;;
*) die "usage: lock.sh status|on|test [owner/repo]" ;;
esac
