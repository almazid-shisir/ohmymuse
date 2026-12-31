#!/usr/bin/env bash
# Creates a project that already passes its own code checks.
# Usage: new-project.sh <name> <stack> [stack...]     stacks: rust python web
set -euo pipefail
export HOME="${HOME:-/home/hatch}"
[ ! -f "$HOME/workspace/bin/rehydrate.sh" ] || source "$HOME/workspace/bin/rehydrate.sh"

usage() { echo "usage: new-project.sh <name> <rust|python|web> [more stacks]" >&2; exit 2; }
[ "$#" -ge 2 ] || usage
name="$1"; shift
[[ "$name" =~ ^[a-z0-9][a-z0-9-]*$ ]] || { echo "name: use small letters, numbers and - only" >&2; exit 2; }
for s in "$@"; do case "$s" in rust|python|web) ;; *) usage ;; esac; done

tpl="${OHMYMUSE_TEMPLATE:-$HOME/workspace/project-template}"
dir="$HOME/workspace/projects/$name"
[ ! -e "$dir" ] || { echo "$dir already exists" >&2; exit 1; }
mkdir -p "$dir"; cd "$dir"; git init -q -b main

cp -R "$tpl/.github" "$tpl/tools" "$tpl/tests" "$tpl/PROGRESS.md" .
sed "s/<project>/$name/" "$tpl/SPEC.md" > SPEC.md
cp "$tpl/gitignore" .gitignore
for s in "$@"; do
  cp -R "$tpl/stacks/$s" "$s"
  case "$s" in
    rust)   (cd rust && cargo generate-lockfile -q) ;;
    python) (cd python && uv lock -q) ;;
    web)    (cd web && bun add --silent --dev typescript @types/bun) ;;
  esac
done

git config user.name >/dev/null || git config user.name "Muse"
git config user.email >/dev/null || git config user.email "muse@local.invalid"
git add -A
git commit -q -m "chore: start $name"
echo "Created $dir"
echo "Next: put Claude's SPEC.md and tests/acceptance/ in main, push to GitHub, then load the beast-build skill."
