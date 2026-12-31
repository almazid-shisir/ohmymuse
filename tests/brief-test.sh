#!/usr/bin/env bash
# Checks the copies of other people's work, and that a brief can be written for every row of the rulebook.
set -euo pipefail
kit="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export HOME OHMYMUSE_KIT="$kit"; HOME="$(mktemp -d)"; trap 'rm -rf "$HOME"' EXIT
bad=0; n=0
ok() { n=$((n+1)); echo "ok   $*"; }
fail() { bad=$((bad+1)); echo "FAIL $*"; }
has() { [[ "$2" == *"$3"* ]] && ok "$1" || { fail "$1: no \"$3\""; }; }
lacks() { [[ "$2" != *"$3"* ]] && ok "$1" || { fail "$1: found \"$3\""; }; }
brief() { python3 "$kit/scripts/brief.py" "$@"; }
text() { cat "$(sed -E 's/^Read ([^ ]+) before.*/\1/' <<<"$1")"; }

[ "${1:-}" = --offline ] || { bash "$kit/scripts/update-library.sh" --check >/dev/null && ok "every copy matches its original" || fail "a copy differs from its original"; }
while read -r _ target repo commit _; do
  row="$(grep -F "$repo" "$kit/library/README.md" || true)"
  [[ "$row" == *"${commit:0:7}"* ]] && ok "$target names $repo and its version" || fail "$target: library/README.md lacks $repo or ${commit:0:7}"
  ls "$kit/$target"/LICENSE* >/dev/null 2>&1 || grep -q '^license:' "$kit/$target/SKILL.md" || fail "$target has no licence"
done < <(grep -E '^copy ' "$kit/scripts/update-library.sh")

p="$HOME/workspace/projects/shop"; mkdir -p "$p/tests/acceptance/02-login"; cd "$p"; git init -q -b main
git config user.name t; git config user.email t@t
cp "$kit/project-template/REVIEW.md" .; printf '[package]\n' > Cargo.toml
echo 'exit 1' > tests/acceptance/02-login/run.sh
sed -e 's/<project>/shop/' -e 's/<user can log in>/a user can log in/' -e 's/| `<paths>` |/| `src\/x\/` |/' "$kit/project-template/SPEC.md" > SPEC.md
printf '\n### 02-login\n- When the password is wrong, then the page says "wrong password".\n- When it is right, then the page says "hello".\n' >> SPEC.md
git add -A; git commit -qm start

out="$(brief build 02-login 2>&1 || true)"; has "no build on main" "$out" "git switch build/"
git switch -qc build/first
line="$(brief build 02-login)"; b="$(text "$line")"
has "one line starts the builder" "$line" "before anything else"
has "goal from the spec" "$b" "a user can log in"
has "the part's own rules" "$b" 'the page says "wrong password"'
has "neighbours are named" "$b" "03-catalog"
has "the rulebook's common rules" "$b" "Three failed rounds of the same check"
has "the rulebook's voice" "$b" "Answer first: result, then evidence"
has "pstack's worker rules" "$b" "You are working for the operator"
has "this kit's overlay" "$b" "heavy.sh"
has "smallest change" "$b" "Make the smallest change that meets the task"
has "the review checklist" "$b" "Review instructions"
has "Rust work reads ohmyrust" "$b" "custom-skills/ohmyrust/SKILL.md"
has "the last line is the task" "$(tail -2 <<<"$b")" "Build part \`02-login\`"
lacks "no slot left open" "$b" "{GOAL}"
lacks "no secrets section" "$b" "Never dump the environment"
[ "$(git -C .worktrees/02-login branch --show-current)" = part/02-login ] && ok "own worktree and branch" || fail "own worktree and branch"
has "a cut-off part goes on" "$(text "$(brief build 02-login)")" "cut off"
has "review names the commit" "$(text "$(brief review 02-login)")" "$(git rev-parse part/02-login)"
v="$(text "$(brief verify 02-login)")"; has "verify lists each claim" "$v" '(2) When it is right'
has "fix asks what is wrong" "$(brief fix 02-login 2>&1 || true)" "say what is wrong"
has "fix carries the bug" "$(text "$(brief fix 02-login GOAL="login says hello to everyone")")" "hello to everyone"
has "merge" "$(text "$(brief merge 02-login)")" "Merge build/first into part/02-login"
has "a missing slot is named" "$(brief web-researcher GOAL=x 2>&1 || true)" 'BUDGET="..."'

for page in "$kit"/library/ai-rulebook/agents/roles/[a-z]*.md; do
  row="$(basename "$page" .md)"; args=()
  for s in $(grep -oE '^\| `\{[A-Z_]+\}`' "$page" | grep -oE '[A-Z_]+'); do args+=("$s=filled-$s"); done
  b="$(text "$(brief "$row" "${args[@]}")")"
  for a in "${args[@]}"; do [[ "$b" == *"${a#*=}"* || "$b" != *"{${a%%=*}}"* ]] || fail "$row: slot ${a%%=*} is open"; done
done
ok "every row of the rulebook gives a brief"

echo; [ "$bad" = 0 ] && echo "All $n checks passed." || { echo "$bad failed"; exit 1; }
