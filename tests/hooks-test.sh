#!/usr/bin/env bash
# Tests the git hooks and lock.sh. A stand-in for gh plays GitHub, so this proves our side only.
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT
export HOME="$box" OHMYMUSE_TEMPLATE="$kit/project-template" UV_CACHE_DIR="${UV_CACHE_DIR:-$box/uv}"
fails=0
# want <ok|text in the refusal> <name> <command>
want() {
  local out rc=0; out="$(eval "$3" 2>&1)" || rc=$?
  if { [ "$1" = ok ] && [ $rc = 0 ]; } || { [ "$1" != ok ] && [ $rc != 0 ] && grep -qF -- "$1" <<<"$out"; }; then echo "ok    $2"
  else echo "FAIL  $2 (rc $rc, wanted: $1)"; tail -5 <<<"$out"; fails=$((fails+1)); fi
}
commit() { git add -A && git commit -qm "$1"; }

bash "$kit/scripts/new-project.sh" demo python >/dev/null || exit 1
cd "$box/workspace/projects/demo" || exit 1
git init -q --bare "$box/hub.git"; git remote add origin "$box/hub.git"
key="123456789:AA$(printf 'b%.0s' {1..33})"   # put together here, so this file holds no key

echo "Commits"
want ok                 "first push of main"            'git push -q -u origin main'
echo x >> README.md
want "pull requests"    "commit on main"                'commit x'
git switch -qc part/01
want ok                 "commit on a part branch"       'commit x'
echo x >> SPEC.md
want "locked: SPEC.md"  "spec changed on a part branch" 'commit x'
git switch -qc spec/one
want ok                 "spec changed on a spec branch" 'commit spec'
echo x >> tools/gate.sh
want "changes the judge" "judge changed on a spec branch" 'commit x'
git reset -q --hard; git switch -q part/01
echo "t = '$key'" > python/app/bot.py
want "Telegram bot token" "secret in a file"            'commit x'
git add -A; out="$(git commit -m x 2>&1)"
if [[ "$out" == *"$key"* ]]; then echo "FAIL  the refusal shows the secret"; fails=$((fails+1)); else echo "ok    the refusal hides the secret"; fi
git reset -q --hard; echo "A=1" > .env; git add -f .env
want "holds secrets"    ".env forced in"                'git commit -qm x'
git reset -q --hard
git worktree add -q -b part/02 .worktrees/02; echo x >> .worktrees/02/SPEC.md
want "locked: SPEC.md"  "the same in a worktree"        'cd .worktrees/02 && commit x'
echo old > shared; commit a; git switch -qc spec/two main; echo new >> SPEC.md; echo new > shared; commit s
git switch -q part/01; git merge -q spec/two >/dev/null 2>&1; echo both > shared
want ok                 "merging the owner's newer spec" 'commit merge'

echo "Pushes"
want ok                 "push a branch"                 'git push -q origin part/01'
want "pull requests"    "push to main"                  'git push -q origin part/01:main'
git commit -q --amend -m other
want "erase work"       "forced push"                   'git push -q --force origin part/01'
git reset -q --hard origin/part/01; echo "t = '$key'" > note; git add -A; git commit -q --no-verify -m x
want "hold a secret"    "secret that skipped the first hook" 'git push -q origin part/01'
git reset -q --hard origin/part/01
git clone -q -b main "$box/hub.git" ../clone; mkdir -p "$box/workspace/bin"; printf '#!/bin/bash\n' > "$box/workspace/bin/verify.sh"; chmod +x "$box/workspace/bin/verify.sh"
bash "$kit/scripts/ready.sh" >/dev/null
want ok                 "ready.sh turns the hooks on in a clone" '[ "$(git -C ../clone config core.hooksPath)" = tools/hooks ]'

echo "lock.sh"
mkdir -p "$box/bin" "$box/gh"; export PATH="$box/bin:$PATH" GH="$box/gh" LOCK_TEST_TRIES=2 LOCK_TEST_PAUSE=0
cat > "$box/bin/gh" <<'STUB'
#!/usr/bin/env bash
filter=.; args=("$@"); for i in "${!args[@]}"; do [ "${args[i]}" != --jq ] || filter="${args[i+1]}"; done
say() { jq -r "$filter" <<<"$1"; exit 0; }
case "$*" in
  *rules/branches/main*) say "$(cat "$GH/rules" 2>/dev/null || echo '[]')" ;;
  *"-X POST"*rulesets*|*"-X PUT"*rulesets*) [ ! -e "$GH/noadmin" ] || { echo "HTTP 403"; exit 1; }
     tee "$GH/body" | jq .rules > "$GH/rules"; echo "${*:3:2}" >> "$GH/calls"; echo '[{"id":7,"name":"main lock (ohmymuse)"}]' > "$GH/sets" ;;
  *rulesets*) [ ! -e "$GH/free" ] || { echo "Upgrade to GitHub Pro or make this repository public"; exit 1; }
     say "$(cat "$GH/sets" 2>/dev/null || echo '[]')" ;;
  *state=closed*) echo closed >> "$GH/calls" ;;
  */status*) say "{\"statuses\":[{\"context\":\"judge-part\",\"state\":\"success\"}$(cat "$GH/judge" 2>/dev/null)]}" ;;
  *pulls/5*) say "{\"mergeable_state\":\"$(cat "$GH/merge")\"}" ;;
  */pulls*) say '{"number":5}' ;;
  *actions/jobs/9/logs*) cat "$GH/log" ;;
  *actions/runs/8/jobs*) say '{"jobs":[{"id":9}]}' ;;
  *actions/runs*) say '{"workflow_runs":[{"id":8,"path":".github/workflows/gate.yml"}]}' ;;
  *repos/o/r*) say '{"permissions":{"admin":true}}' ;;
esac
STUB
chmod +x "$box/bin/gh"; lock="$kit/scripts/lock.sh"; red=',{"context":"judge","state":"failure"}'
want "lacks: pull_request" "an open main is reported"   'bash "$lock" status o/r'
touch "$GH/free";    want "GitHub Free"    "private repository on the free plan" 'bash "$lock" on o/r'; rm "$GH/free"
touch "$GH/noadmin"; want "The owner has"  "login without admin rights" 'bash "$lock" on o/r'; rm "$GH/noadmin"
want ok                 "lock on"                       '[[ "$(bash "$lock" on o/r)" == LOCKED* ]]'
want ok                 "lock on again changes the same rule" 'bash "$lock" on o/r && tail -1 "$GH/calls" | grep -q "rulesets/7"'
want ok                 "nobody may bypass the plain lock" 'jq -e ".bypass_actors == []" "$GH/body"'
want ok                 "with --approval the owner still can" 'bash "$lock" on o/r --approval && jq -e ".bypass_actors[0].actor_id == 5 and .rules[2].parameters.required_approving_review_count == 1" "$GH/body"'
jq 'map(if .type=="required_status_checks" then .parameters.required_status_checks[0].integration_id=1 else . end)' "$GH/rules" > "$GH/r2"; mv "$GH/r2" "$GH/rules"
want "judge from GitHub" "a judge from another source"  'bash "$lock" status o/r'
t() { git remote set-url origin "$box/hub.git"; bash "$lock" test o/r; }
echo blocked > "$GH/merge"; echo "FAILED lock_test_must_fail" > "$GH/log"
want "never answered"   "test: no judge"                t
echo "${red/failure/success}" > "$GH/judge"; want "said success" "test: judge passes a broken test" t
echo "$red" > "$GH/judge";                   want ok "test: red and blocked" '[[ "$(t)" == *"LOCK WORKS"* ]]'
echo unstable > "$GH/merge";                 want "still merge" "test: red but not blocked" t
echo blocked > "$GH/merge"; echo "no uv" > "$GH/log"; want "LOCK UNSURE" "test: red for another reason" t
want ok                 "the test cleans up"            '[ "$(grep -c closed "$GH/calls")" = 5 ] && ! git ls-remote origin | grep -q lock-test && ! git branch --list "lock-test/*" | grep -q .'

echo; [ "$fails" = 0 ] && echo "All as expected." || { echo "$fails wrong"; exit 1; }
