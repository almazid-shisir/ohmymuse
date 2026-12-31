#!/usr/bin/env bash
# The example of the Claude skill, from its spec to the finished product. The code that agents would write is in
# tests/notes. Needs a computer with the kit. When the kit is in another home folder, KIT_HOME names it: then the
# project is made there, and a fresh clone runs the gate here, with only what tools/setup.sh installs on GitHub.
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
fails=0; ok() { if [ "$2" = 0 ]; then echo "ok    $1"; else echo "FAIL  $1"; tail -"${3:-30}" "$box/out"; fails=$((fails+1)); fi; }

awk '/^````/ {inside = !inside; next} inside' "$kit/claude-skill/muse-architect/SKILL.md" > "$box/SPEC.md"
python3 "$kit/scripts/spec.py" check "$box/SPEC.md" > "$box/out" 2>&1; ok "the spec in the Claude skill has no mistakes" $?

mkdir -p "$box/muse/workspace"; cp -R "$kit/project-template" "$box/muse/workspace/"
HOME="$box/muse" bash "$kit/tests/make.sh" notes --spec "$box/SPEC.md" --local > "$box/out" 2>&1; ok "it makes a project" $?
cd "$box/muse/workspace/projects/notes" || exit 1
git config core.hooksPath /dev/null
cp -R "$kit/tests/notes/." .
sed -i '/^\[workspace.dependencies\]/a axum = "0.8"\ntokio = { version = "1", features = ["rt-multi-thread", "macros", "net"] }\nrusqlite = { version = "0.44", features = ["bundled"] }\ntempfile = "3"' rust/Cargo.toml
sed -i 's/^- \[ \]/- [x]/' PROGRESS.md; git add -A; git commit -qm "all parts"

git clone -q --branch build/notes "$PWD" "$box/runner"; cd "$box/runner" || exit 1
export GATE_BRANCH=build/notes PR_BODY=$'Verified: every test\n\nNot verified: slow computers'
if [ -n "${KIT_HOME:-}" ]; then
  GITHUB_PATH="$box/path" bash tools/setup.sh > "$box/out" 2>&1; ok "tools/setup.sh installs what the project needs" $?
  while read -r d; do PATH="$d:$PATH"; done < "$box/path"; export PATH
fi
bash tools/gate.sh origin/main > "$box/out" 2>&1; ok "every check is green on another computer" $?
grep -E "passed goal|[0-9]+ passed" "$box/out" | tail -2
sed -i 's/Search/Look for/' rust/crates/page/src/page.html rust/crates/page/src/lib.rs; git commit -qam "a page without its search"
! bash tools/gate.sh origin/main > "$box/out" 2>&1 && grep -q "acceptance test failed: 04-page" "$box/out"; ok "a page that lost its search is red" $?
[ -n "$(find .evidence -name '*.png')" ]; ok "with a picture" $?
echo; [ "$fails" = 0 ] && echo "The example works." || { echo "$fails failed"; exit 1; }
