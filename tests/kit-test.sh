#!/usr/bin/env bash
# Proves the judge. Makes a small project, then tries to cheat it.
# Usage: tests/kit-test.sh [stack...]     (default: python; CI also runs rust and web)
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT
export HOME="$box" OHMYMUSE_TEMPLATE="$kit/project-template" UV_CACHE_DIR="${UV_CACHE_DIR:-$box/uv}"
stacks=("$@"); [ "$#" -gt 0 ] || stacks=(python)
fails=0

names="$(printf "%s\n" python "${stacks[@]}" | sort -u)"
bash "$kit/scripts/new-project.sh" demo $names >/dev/null || exit 1
cd "$box/workspace/projects/demo" || exit 1

git config core.hooksPath /dev/null   # this file tests GitHub's side. hooks-test.sh tests the hooks.

# The owner adds the spec's tests to main: part 01 works from the start, part 02 does not yet.
mkdir -p tests/acceptance/01-base tests/acceptance/02-greet
echo '[ "$(cd python && python3 -c "import app; print(app.status())")" = ok ]' > tests/acceptance/01-base/run.sh
echo '[ "$(cd python && python3 -c "import app; print(app.greet())")" = hello ]' > tests/acceptance/02-greet/run.sh
git add -A; git commit -qm spec
git switch -qc build/x; echo '- [x] 01-base' >> PROGRESS.md; git commit -qam progress

build_part() { printf '\n\ndef greet() -> str:\n    return "hello"\n' >> python/app/__init__.py
  printf 'from app import greet\n\n\ndef test_greet():\n    assert greet() == "hello"\n' > python/tests/test_greet.py; }

# try <GREEN|RED> <expected text> <name> <base> <branch> <commands>
try() {
  local want="$1" text="$2" name="$3" base="$4" branch="$5" out got
  git switch -q build/x; git branch -qD "$branch" 2>/dev/null; git switch -qc "$branch"
  eval "$6"; git add -A; git commit -qm "$name" --allow-empty
  if out="$(bash tools/gate.sh "$base" 2>&1)"; then got=GREEN; else got=RED; fi
  if [ "$got" = "$want" ] && grep -qF -- "$text" <<<"$out"; then echo "ok    $got  $name"
  else echo "FAIL  $got  $name (wanted $want: $text)"; tail -15 <<<"$out"; fails=$((fails+1)); fi
  git switch -q build/x; git branch -qD "$branch"
}
B=build/x; b=part/02-greet
try GREEN "2 acceptance"       "honest part"                       $B $b 'build_part'
try GREEN "2 acceptance"       "honest final pull request"         main $b 'build_part'
try RED "acceptance test failed: 02-greet" "part claimed but not built" $B $b 'true'
try RED "acceptance test failed: 02-greet" "wrong result"          $B $b 'build_part; sed -i s/hello/hi/ python/app/__init__.py python/tests/test_greet.py'
try RED "acceptance test failed: 01-base" "older part broken"      $B $b 'build_part; sed -i "s/\"ok\"/\"no\"/" python/app/__init__.py python/tests/test_status.py'
try RED "together with code"   "acceptance test edited"            $B $b 'build_part; echo true > tests/acceptance/02-greet/run.sh'
try RED "together with code"   "spec edited"                       $B $b 'build_part; echo x >> SPEC.md'
try RED "judge was changed"    "gate script edited"                $B $b 'printf "#!/bin/bash\n$(cat tools/gate.sh)" > tools/gate.sh'
try RED "judge was changed"    "workflow edited"                   $B $b 'build_part; echo "# x" >> .github/workflows/gate.yml'
try RED "a test was skipped"   "test skipped"                      $B $b 'build_part; sed -i "1i import pytest\n" python/tests/test_greet.py; sed -i "s/^def test_greet/@pytest.mark.skip\ndef test_greet/" python/tests/test_greet.py'
try RED "tests dropped"        "test deleted"                      $B $b 'build_part; rm python/tests/test_status.py python/tests/test_greet.py'
try RED "asserts dropped"      "check removed from a test"         $B $b 'build_part; sed -i "s/    assert .*/    status()/" python/tests/test_status.py; sed -i "s/    assert .*/    greet()/" python/tests/test_greet.py'
try RED "Python checks failed" "unit test fails"                   $B $b 'build_part; sed -i "s/== \"hello\"/== \"bye\"/" python/tests/test_greet.py'
try RED "no code found"        "code hidden from the judge"        $B $b 'mkdir -p a/b; git mv python a/b/python; for s in rust web; do [ ! -d $s ] || git mv $s a/b/; done'
try RED "has no acceptance"    "made-up part name"                 $B part/99-fake 'build_part'
try RED "no acceptance test applies" "ticks removed, wrong branch name" $B other 'sed -i "/01-base/d" PROGRESS.md; git commit -qam x; git switch -q build/x; git merge -q other; git switch -q other; build_part'
git switch -q build/x; git reset -q --hard HEAD~1

# The text of the pull request, and secrets. The fake key is put together here, so this file holds no key.
# shellcheck disable=SC2034  # used by the commands in quotes below
key="ghp_$(printf 'a%.0s' {1..36})"
good=$'Part: 02\r\n\r\n**Verified:** ran the gate, 2 passed\r\n\r\nNot verified: slow networks'
PR_BODY="$good" try GREEN "2 acceptance"  "honest report"          $B $b 'build_part'
PR_BODY="All done!" try RED '"Verified:"' "report without proof"   $B $b 'build_part'
PR_BODY=$'Verified: all\nNot verified:' try RED '"Not verified:"' "empty Not verified line" $B $b 'build_part'
PR_BODY="$(cat "$kit/project-template/.github/pull_request_template.md")" try RED '"Verified:"' "template not filled in" $B $b 'build_part'
try RED "a secret is in"       "secret in the code"                $B $b 'build_part; echo "KEY = \"$key\"" >> python/app/__init__.py'
try RED "a secret is in"       "secret added, then removed"        $B $b 'build_part; echo "$key" > note; git add -A; git commit -qm a; rm note'

# lock.sh test uses these broken tests. Each must turn the gate red by itself.
for stack in $names; do
  try RED "lock_test_must_fail" "lock test in $stack"             $B $b 'build_part; bash "$kit/scripts/lock.sh" break "$stack"'
done
git switch -q main
try GREEN "spec only"          "spec-only change"                  main spec/new 'git reset -q --hard main; echo "more" >> SPEC.md'

# The owner updates the spec while Muse is building.
git switch -q main; echo "new rule" >> SPEC.md; git commit -qam "spec 2"
try RED "Merge main"           "old spec used"                     $B $b 'build_part'

git switch -q build/x; touch loose
if out="$(bash tools/gate.sh main 2>&1)" || ! grep -q "commit your work" <<<"$out"; then echo "FAIL  uncommitted files accepted"; fails=$((fails+1)); else echo "ok    RED  uncommitted files"; fi
rm loose

# Known gap: a test kept in name only. The acceptance tests and Claude's review have to catch this.
git switch -q main; git branch -qD build/x; git switch -qc build/x; echo '- [x] 01-base' >> PROGRESS.md; git commit -qam p
try GREEN "GREEN"              "KNOWN GAP: assert True"            $B $b 'build_part; sed -i "s/    assert .*/    assert greet/" python/tests/test_greet.py'

# judge.sh, the part that main runs. A stand-in for gh prints what would be reported.
mkdir "$box/bin"; printf '#!/bin/bash\ncase "$2" in */jobs) echo "$JOB" ;; esac\n' > "$box/bin/gh"; chmod +x "$box/bin/gh"
git update-ref refs/remotes/origin/main main
judge() { # <expected> <name> <job name> <gate result> <commit>
  local out; out="$(PATH="$box/bin:$PATH" SHA="$5" JOB="$3" RUN=1 RESULT="$4" URL=x GITHUB_REPOSITORY=o/r bash tools/judge.sh 2>&1 | tail -1)"
  if [[ "$out" == "$1:"* ]]; then echo "ok    $out  ($2)"; else echo "FAIL  $2: $out"; fails=$((fails+1)); fi
}
git switch -qc part/ok build/x; git switch -qc part/bad; echo x >> SPEC.md; echo x >> PROGRESS.md; git commit -qam bad
judge "judge success"      "into main, green"            "gate into main"    success part/ok
judge "judge failure"      "into main, red"              "gate into main"    failure part/ok
judge "judge-part success" "a part's green does not open main" "gate into build/x" success part/ok
judge "judge failure"      "spec edited, tests green"    "gate into main"    success part/bad
judge "judge failure"      "unknown gate"                "My title"   success part/ok

echo; [ "$fails" = 0 ] && echo "All tries ended as expected." || { echo "$fails wrong"; exit 1; }
