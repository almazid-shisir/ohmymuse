#!/usr/bin/env bash
# The judge. GitHub runs this on every pull request. Muse can run it too, through heavy.sh.
# Usage: tools/gate.sh [base-ref]     (default: origin/main, or main if there is no remote)
#
# On a pull request into main, every acceptance test must pass.
# On a pull request from part/<id> into another branch, <id> and every part
# already ticked in PROGRESS.md must pass.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

red() { echo "RED: $*" >&2; exit 1; }
step() { echo; echo "== $*"; }
has_ref() { git rev-parse -q --verify "$1^{commit}" >/dev/null; }

main=main; has_ref origin/main && main=origin/main
base="${1:-$main}"
has_ref "$base" || red "unknown base ref: $base"
branch="${GATE_BRANCH:-$(git branch --show-current)}"
[ -z "$(git status --porcelain)" ] || red "commit your work first. The gate judges commits, not loose files."

step "1. Protected files"
locked="$(bash tools/locked.sh "$main" HEAD)" || { echo "$locked"; exit 1; }
if [ "$locked" = SPEC-ONLY ]; then
  for f in $(git ls-files 'tests/acceptance/*/run.sh'); do bash -n "$f" || red "$f has a syntax error"; done
  echo "GREEN (spec only): no code changed. The owner and Claude must read this one."
  exit 0
fi
git diff --quiet "$main" HEAD -- SPEC.md REVIEW.md tests/acceptance .github tools \
  || red "main has a newer spec or judge. Merge main into this branch first."
echo ok

from="$(git merge-base "$base" HEAD)"
step "2. An honest report"
if [ -n "${PR_BODY+set}" ]; then   # only GitHub knows the text of the pull request
  for line in Verified "Not verified"; do
    grep -qiE "^[ *_>#-]*${line}[*_]*:[*_ ]*[^][:space:]*_<]" <<<"$PR_BODY" \
      || red "the pull request needs a line that starts with \"$line:\" and says what. Write it, and this runs again."
  done
fi
echo ok

step "3. Tests were not weakened"
code=(-- '*.rs' '*.blood' '*.py' '*.ts' '*.tsx' '*.js' '*.jsx' ':!*node_modules*')
skips='#\[ignore|@skip\(|mark\.skip|mark\.xfail|pytest\.skip|unittest\.skip|\b(it|test|describe)\.(skip|only|todo|failing|if|skipIf)\b|\b(xit|xdescribe|xtest)\('
added="$(git diff --no-renames -U0 "$from" HEAD "${code[@]}" | grep -E '^\+[^+]' | grep -nE "$skips" || true)"
[ -z "$added" ] || red "a test was skipped: $added"
count() { { git grep -hoE "$2" "$1" "${code[@]}" 2>/dev/null || true; } | wc -l; }
# shellcheck disable=SC2034  # read by name in the loop below
tests='#\[([a-z_]+::)*test\b|^\s*(async )?def test_|\b(it|test)(\.each[^(]*)?\(|^\s*(priv )?(test|prop) "'
# shellcheck disable=SC2034
asserts='\b(debug_)?assert(_[a-z]+)?!|(^|\{)\s*assert\b|\bexpect\(|\bassert\.[a-zA-Z]+\(|pytest\.raises'
for kind in tests asserts; do
  was="$(count "$from" "${!kind}")"; now="$(count HEAD "${!kind}")"
  echo "$kind: $was -> $now"
  [ "$now" -ge "$was" ] || red "$kind dropped from $was to $now"
  [ "$now" -gt 0 ] || red "there are no $kind"
done

step "4. Code checks"
found=0
need() { command -v "$1" >/dev/null || red "$1 is missing. On Muse run ~/workspace/bin/ready.sh. On GitHub tools/setup.sh installs it."; }
top() { # folders up to one level deep that hold manifest $1, without folders inside another one
  local all d; all="$(git ls-files "$1" "*/$1" | awk -F/ 'NF<=2' | xargs -r -n1 dirname | sort -u)"
  if grep -qx '\.' <<<"$all"; then echo .; else for d in $all; do echo "$d"; done; fi
}
for d in $(top Cargo.toml); do
  found=1; echo "-- Rust in $d"; need ohmyrust
  (cd "$d" && cargo fmt --all --check && cargo clippy --workspace --all-targets --locked -- -D warnings \
    && cargo test --workspace --locked) || red "Rust checks failed in $d"
  # Every rule of ohmyrust but its search for keys, which the owner does not want.
  rules="$(ohmyrust audit --list-rules | awk 'NF && $1 != "HARDCODED_SECRET" {printf "%s%s", s, $1; s=","}')"
  ohmyrust audit --strict --cwd "$d" --rule "$rules" || red "ohmyrust found bad Rust in $d. See: ohmyrust investigate --cwd $d"
done
for d in $(top workspace.blood) $(top package.blood); do
  [ -e "$d/workspace.blood" ] || [ ! -e "$(dirname "$d")/workspace.blood" ] || [ "$d" = . ] || continue   # part of a workspace above
  found=1; echo "-- Blood in $d"; need blood
  (cd "$d" && blood check && blood lint && blood test) || red "Blood checks failed in $d"
  for p in $(cd "$d" && git grep -lE '^\s*entry:' -- '*package.blood' | xargs -r -n1 dirname); do
    (cd "$d/$p" && blood build -o "$(mktemp -d)/app") || red "Blood cannot build $d/$p"
  done
done
for d in $(top pyproject.toml); do
  found=1; echo "-- Python in $d"
  (cd "$d" && uv sync --locked && uv run --locked ruff check . && uv run --locked pytest -q) || red "Python checks failed in $d"
done
for d in $(top package.json); do
  found=1; echo "-- Web in $d"
  (cd "$d" && bun install --frozen-lockfile && bun run typecheck && bun run test \
    && { ! jq -e '.scripts.build' package.json >/dev/null || bun run build; }) || red "web checks failed in $d"
done
[ "$found" = 1 ] || red "no code found. Expected Cargo.toml, workspace.blood, package.blood, pyproject.toml or package.json at the top or one folder down."

step "5. Acceptance tests"
have="$(git ls-files 'tests/acceptance/*/run.sh' | awk -F/ 'NF==4{print $3}' | sort -u)"
if [ "$base" = "$main" ]; then
  want="$have"
else
  ticked() { git show "$1:PROGRESS.md" 2>/dev/null | sed -nE 's/^- \[[xX]\] ([A-Za-z0-9_-]+).*/\1/p' || true; }
  want="$( { ticked "$from"; ticked HEAD; [[ "$branch" != part/* ]] || echo "${branch#part/}"; } | sort -u)"
fi
if [ -z "$want" ] && [[ "$branch" == check/* ]]; then echo "GREEN: this project installs and runs here. No part is built yet."; exit 0; fi
[ -n "$want" ] || red "no acceptance test applies. Claude's spec must add tests/acceptance/<id>/run.sh, and the branch must be part/<id>."
passed=0; elsewhere=""
for id in $want; do
  grep -qx -- "$id" <<<"$have" || red "part $id has no acceptance test"
  echo "-- $id"
  rc=0; timeout "${ACCEPT_TIMEOUT:-600}" bash "tests/acceptance/$id/run.sh" || rc=$?
  # 77 means "no browser on this computer". GitHub always has one, so there it is a failure.
  if [ "$rc" = 77 ] && [ -z "${GITHUB_ACTIONS:-}" ]; then elsewhere="$elsewhere $id"; continue; fi
  [ "$rc" = 0 ] || red "acceptance test failed: $id"
  passed=$((passed+1))
done

echo
[ -z "$elsewhere" ] || echo "NOT TESTED HERE, no browser:$elsewhere. GitHub tests it."
echo "GREEN: $passed acceptance part(s) passed at $(git rev-parse --short HEAD)"
