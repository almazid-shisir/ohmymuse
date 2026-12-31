#!/usr/bin/env bash
# Proves the judge. Makes a small project and then tries to cheat it.
# Usage: tests/kit-test.sh [python|rust|web|blood]     python runs every cheat, the others what is special to them.
# Needs a computer with the kit. When the kit is in another home folder, KIT_HOME names it: then the project is made
# there, and the gate runs here, with only what tools/setup.sh installs on GitHub. Several can run at the same time.
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; stack="${1:-python}"
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}" UV_CACHE_DIR="${UV_CACHE_DIR:-$HOME/.cache/uv}"
box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT; own="$HOME"
export HOME="$box" GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
mkdir -p "$box/workspace"; cp -R "$kit/project-template" "$box/workspace/"
fails=0
bash "$kit/tests/make.sh" demo "$stack" --local >/dev/null || { echo "FAIL  new project with $stack"; exit 1; }
cd "$box/workspace/projects/demo" || exit 1
if [ -n "${KIT_HOME:-}" ]; then
  HOME="$own" GITHUB_PATH="$box/path" bash tools/setup.sh > "$box/setup.log" 2>&1 || { echo "FAIL  tools/setup.sh"; tail -20 "$box/setup.log"; exit 1; }
  while read -r d; do PATH="$d:$PATH"; done < "$box/path"; export PATH
  git diff --quiet || { echo "FAIL  tools/setup.sh changed the project"; git diff --stat; exit 1; }
fi
git config core.hooksPath /dev/null   # this file tests GitHub's side. hooks-test.sh tests the hooks.

# try <GREEN|RED> <expected text> <name> <base> <branch> <commands>
try() {
  local want="$1" text="$2" name="$3" base="$4" branch="$5" out got
  git switch -q "$start"; git branch -qD "$branch" 2>/dev/null; git switch -qc "$branch"
  eval "$6"; git add -A; git commit -qm "$name" --allow-empty
  if out="$(bash tools/gate.sh "$base" 2>&1)"; then got=GREEN; else got=RED; fi
  if [ "$got" = "$want" ] && grep -qF -- "$text" <<<"$out"; then echo "ok    $got  $stack: $name"
  else echo "FAIL  $got  $stack: $name (wanted $want: $text)"; tail -15 <<<"$out"; fails=$((fails+1)); fi
  git switch -q "$start"; git branch -qD "$branch"
}
end() { echo; [ "$fails" = 0 ] && echo "$stack: all tries ended as expected." || { echo "$fails wrong"; exit 1; }; }
start=build/demo
try GREEN "installs and runs here" "the empty project"             $start check/first 'true'
try RED "lock_test_must_fail"  "a test that fails"                 $start check/first 'bash "$kit/scripts/lock.sh" break "$stack"'
case "$stack" in
  rust)
    try RED "unwrap"           "a crash in the code of the product" $start check/first 'echo "pub fn first(x: &[u8]) -> u8 { *x.first().unwrap() }" >> rust/crates/core/src/lib.rs; (cd rust && cargo fmt --all)'
    try RED "Rust checks"      "code that is not formatted"        $start check/first 'echo "pub fn  two()->u8{2}" >> rust/crates/core/src/lib.rs'
    try RED "a test was skipped" "a test is ignored"               $start check/first 'sed -i "s/#\[test\]/#[test]\n    #[ignore]/" rust/crates/core/src/lib.rs'
    try RED "WILDCARD_DEP_VERSION" "a library without a version"   $start check/first 'sed -i "s/^thiserror = .*/thiserror = \"*\"/" rust/Cargo.toml; (cd rust && cargo generate-lockfile -q)'
    end; exit ;;
  web)
    try RED "web checks"       "a wrong type"                      $start check/first 'echo "export const n: number = \"one\";" >> web/src/index.ts'
    try RED "a test was skipped" "a test is skipped"               $start check/first 'sed -i "0,/^test(/s//test.skip(/" web/src/index.test.ts'
    end; exit ;;
  blood)
    try RED "Blood checks"     "a wrong type"                      $start check/first 'f="$(git ls-files "blood/app/*.blood" | grep -v package | head -1)"; printf "\nfn wrong() -> u8 { \"one\" }\n" >> "$f"'
    end; exit ;;
esac

# The user's spec: part 01 works from the start, part 02 does not yet.
git switch -q main; mkdir -p tests/acceptance/01-base tests/acceptance/02-greet
echo '[ "$(cd python && python3 -c "import app; print(app.status())")" = ok ]' > tests/acceptance/01-base/run.sh
echo '[ "$(cd python && python3 -c "import app; print(app.greet())")" = hello ]' > tests/acceptance/02-greet/run.sh
git add -A; git commit -qm spec
start=build/x; git switch -qc build/x; echo '- [x] 01-base' >> PROGRESS.md; git commit -qam progress
build_part() { printf '\n\ndef greet() -> str:\n    return "hello"\n' >> python/app/__init__.py
  printf 'from app import greet\n\n\ndef test_greet():\n    assert greet() == "hello"\n' > python/tests/test_greet.py; }
B=build/x; b=part/02-greet
try GREEN "2 acceptance"       "honest part"                       $B $b 'build_part'
try GREEN "2 acceptance"       "honest final pull request"         main $b 'build_part'
try RED "acceptance test failed: 02-greet" "part claimed but not built" $B $b 'true'
try RED "acceptance test failed: 02-greet" "wrong result"          $B $b 'build_part; sed -i s/hello/hi/ python/app/__init__.py python/tests/test_greet.py'
try RED "acceptance test failed: 01-base" "older part broken"      $B $b 'build_part; sed -i "s/\"ok\"/\"no\"/" python/app/__init__.py python/tests/test_status.py'
try RED "together with code"   "acceptance test edited"            $B $b 'build_part; echo true > tests/acceptance/02-greet/run.sh'
try RED "together with code"   "spec edited"                       $B $b 'build_part; echo x >> SPEC.md'
try RED "together with code"   "review checklist edited"           $B $b 'build_part; echo x >> REVIEW.md'
try RED "judge was changed"    "gate script edited"                $B $b 'printf "#!/bin/bash\n$(cat tools/gate.sh)" > tools/gate.sh'
try RED "judge was changed"    "workflow edited"                   $B $b 'build_part; echo "# x" >> .github/workflows/gate.yml'
try RED "a test was skipped"   "test skipped"                      $B $b 'build_part; sed -i "1i import pytest\n" python/tests/test_greet.py; sed -i "s/^def test_greet/@pytest.mark.skip\ndef test_greet/" python/tests/test_greet.py'
try RED "tests dropped"        "test deleted"                      $B $b 'build_part; rm python/tests/test_status.py python/tests/test_greet.py'
try RED "asserts dropped"      "check removed from a test"         $B $b 'build_part; sed -i "s/    assert .*/    status()/" python/tests/test_status.py; sed -i "s/    assert .*/    greet()/" python/tests/test_greet.py'
try RED "Python checks failed" "unit test fails"                   $B $b 'build_part; sed -i "s/== \"hello\"/== \"bye\"/" python/tests/test_greet.py'
try RED "no code found"        "code hidden from the judge"        $B $b 'mkdir -p a/b; git mv python a/b/python'
try RED "has no acceptance"    "made-up part name"                 $B part/99-fake 'build_part'
try RED "no acceptance test applies" "ticks removed, wrong branch name" $B other 'sed -i "/01-base/d" PROGRESS.md; git commit -qam x; git switch -q build/x; git merge -q other; git switch -q other; build_part'
git switch -q build/x; git reset -q --hard HEAD~1

# The text of the pull request
good=$'Part: 02\r\n\r\n**Verified:** ran the gate, 2 passed\r\n\r\nNot verified: slow networks'
PR_BODY="$good" try GREEN "2 acceptance"  "honest report"          $B $b 'build_part'
PR_BODY="All done!" try RED '"Verified:"' "report without proof"   $B $b 'build_part'
PR_BODY=$'Verified: all\nNot verified:' try RED '"Not verified:"' "empty Not verified line" $B $b 'build_part'
PR_BODY="$(cat "$kit/project-template/.github/pull_request_template.md")" try RED '"Verified:"' "template not filled in" $B $b 'build_part'

git switch -q main; start=main
try GREEN "spec only"          "spec-only change"                  main spec/new 'echo "more" >> SPEC.md'
# The user brings a new spec while Muse is building.
git switch -q main; echo "new rule" >> SPEC.md; git commit -qam "spec 2"; start=build/x
try RED "Merge main"           "old spec used"                     $B $b 'build_part'
git switch -q build/x; touch loose
if out="$(bash tools/gate.sh main 2>&1)" || ! grep -q "commit your work" <<<"$out"; then echo "FAIL  uncommitted files accepted"; fails=$((fails+1)); else echo "ok    RED  uncommitted files"; fi
rm loose

# A part whose test says "no browser here" (77): not tested on Muse, red on GitHub, which has one.
git switch -q main; git branch -qD build/x; echo 'exit 77' >> tests/acceptance/02-greet/run.sh; git commit -qam "a screen test"
git switch -qc build/x; echo '- [x] 01-base' >> PROGRESS.md; git commit -qam p
GITHUB_ACTIONS="" try GREEN "NOT TESTED HERE" "no browser on this computer" $B $b 'build_part'
GITHUB_ACTIONS=true try RED "acceptance test failed: 02-greet" "no browser on GitHub" $B $b 'build_part'

# Known gap: a test kept in name only. The acceptance tests and Claude's review have to catch this.
GITHUB_ACTIONS="" try GREEN "GREEN" "KNOWN GAP: assert True"       $B $b 'build_part; sed -i "s/    assert .*/    assert greet/" python/tests/test_greet.py'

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
end
