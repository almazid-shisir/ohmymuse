#!/usr/bin/env bash
# Makes a project that already passes its own checks, in a private GitHub repository of the user.
#   new-project.sh <name> --spec <SPEC.md>              the languages come from the spec
#   new-project.sh <name> <rust|blood|python|web>...    without a spec
#   --local                                             without GitHub
# Run it again at any time. A project that is already here or on GitHub is brought back and gets the new spec,
# and a run that was cut off goes on where it stopped.
set -euo pipefail
export HOME="${HOME:-/home/hatch}"
bin="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; w="$HOME/workspace"
[ ! -f "$w/bin/rehydrate.sh" ] || source "$w/bin/rehydrate.sh"
stop() { echo "new-project.sh: $*" >&2; exit 1; }

name=""; spec=""; github=1; stacks=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;;
    --spec) spec="${2:?--spec needs a file}"; shift ;;
    --local) github=0 ;;
    rust|blood|python|web) [ -n "$name" ] && stacks+=("$1") || name="$1" ;;
    -*) stop "unknown option $1. See --help" ;;
    *) [ -z "$name" ] || stop "unknown language $1. Use rust, blood, python or web"; name="$1" ;;
  esac; shift
done
[[ "$name" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] || stop "give a name of small letters, digits and -, like orders-desk"
if [ -n "$spec" ]; then
  "$bin/spec.py" check "$spec"
  [ "${#stacks[@]}" -gt 0 ] || read -ra stacks <<<"$(python3 -c 'import sys; sys.path.insert(0, sys.argv[1]); import spec; print(*spec.read(open(sys.argv[2], encoding="utf-8").read()).stacks)' "$bin" "$spec")"
fi
dir="$w/projects/$name"; repo=""
[ "${#stacks[@]}" -gt 0 ] || [ -e "$dir" ] || stop "say what it is built with: rust, blood, python or web"

if [ "$github" = 1 ]; then
  if ! "$bin/login.sh" status >/dev/null 2>&1; then   # it also gives git this login, and commits the user's name
    "$bin/login.sh"; echo "GitHub is not connected yet. Show the user this link and code, and run the same command again when they are done."; exit 3
  fi
  repo="$(cat "$w/.ohmymuse/login/github.user")/$name"
fi
url="${SYNC_HOST:-https://github.com}/$repo"; page="https://github.com/$repo/blob/muse/muse.md"
add_language() { # an empty project that passes its own checks, in a folder with the name of the language
  case "$1" in
    rust)   # ohmyrust makes the workspace. Each part of a spec gets its own crate in rust/crates/.
      ohmyrust new workspace "$name" >/dev/null; mv "$name" rust
      sed -i 's#^members = .*#members = ["crates/*"]#' rust/Cargo.toml
      sed -i 's#^\.ohmyrust/$#.ohmyrust/receipt.json#' rust/.gitignore
      printf '# GitHub uses the same Rust as the computer this project was made on.\n[toolchain]\nchannel = "%s"\nprofile = "minimal"\ncomponents = ["rustfmt", "clippy"]\n' \
        "$(rustc --version | cut -d' ' -f2)" > rust/rust-toolchain.toml
      (cd rust && cargo generate-lockfile -q) ;;
    blood)  # each part gets its own package in blood/
      blood new blood --workspace >/dev/null
      (cd blood && blood new app >/dev/null && sed -i 's/members: \[\]/members: ["app"]/' workspace.blood \
        && blood toolchain use "$(blood --version | grep -oE '[0-9]+(\.[0-9]+)+' | sed -n 1p)" >/dev/null) ;;
    python) cp -R "$tpl/stacks/python" python; (cd python && uv lock -q) ;;
    web)    cp -R "$tpl/stacks/web" web; (cd web && bun add --silent --dev typescript @types/bun) ;;
  esac
}
follow_spec() { # a new spec can name other languages than the project has
  local s start did=""; cd "$dir"
  [[ "$(git branch --show-current)" == build/* ]] || return 0
  start="$(git rev-list --max-parents=0 HEAD | tail -1)"
  for s in rust blood python web; do
    if [[ " ${stacks[*]} " == *" $s "* ]]; then [ -n "$(git ls-files -- "$s")" ] || { rm -rf "$s"; add_language "$s"; git add -A -- "$s"; did+=" with $s"; }
    elif [ -d "$s" ] && git diff --quiet "$start" HEAD -- "$s"; then git rm -rq -- "$s"; rm -rf "$s"; did+=" without $s"; fi   # nobody has used it yet
  done
  [ -n "$did" ] || return 0
  git commit -qm "chore: the spec wants the project$did"; echo "The project goes on$did"
  [ -z "$repo" ] || git push -q origin HEAD
}
taken() { [ "$(gh api "repos/$repo" --jq '.full_name | ascii_downcase' 2>/dev/null)" = "${repo,,}" ]; }   # GitHub also answers to the old name of a renamed one
other() { trap - EXIT; stop "you already have another project $repo on GitHub. Choose another name"; }
connect() { # the private repository, its first branches and the live save. What is there already stays, so this finishes a run that was cut off.
  [ -e "$dir/.git" ] || stop "$dir is there already, and it is no project"
  cd "$dir"
  if [ -z "$repo" ]; then git config ohmymuse.local true; return 0; fi   # next.py goes on without GitHub only when somebody asked for that
  trap '[ $? = 0 ] || echo "new-project.sh: $name is not on GitHub completely yet. Run the same command again, and it goes on from here." >&2' EXIT
  if ! git remote get-url origin >/dev/null 2>&1; then
    if taken; then
      there="$(git ls-remote --heads "$url")"
      [ -z "$there" ] && [ "$(gh api "repos/$repo" --jq .private)" = true ] || other
    else gh api user/repos -f name="$name" -F private=true -f description="Built by Muse from a spec by Claude" >/dev/null; fi
    gh api -X PUT "repos/$repo/topics" -f 'names[]=ohmymuse' >/dev/null
    git remote add origin "$url"
  fi
  # main alone and first, so that GitHub makes it the default branch: judge.yml runs from there. A branch with a remote was pushed before.
  for s in main "build/$name"; do git config "branch.$s.remote" >/dev/null || git push -q -u origin "$s"; done
  "$bin/sync.sh" add "$name"; "$bin/sync.sh" start
  trap - EXIT; echo "On GitHub: https://github.com/$repo"; echo "Where the build stands: $page"
}
tpl="$w/project-template"
if [ ! -e "$dir" ] && [ -n "$repo" ] && taken; then
  there="$(git ls-remote --heads "$url")"
  if [ -n "$there" ]; then
    [[ "$(gh api "repos/$repo" --jq '.topics | join(" ")')" == *ohmymuse* ]] || other
    "$bin/sync.sh" restore "$repo"
  fi
fi
if [ -e "$dir" ]; then
  connect
  [ -z "$spec" ] || { "$bin/spec.py" save "$spec" "$name"; follow_spec; }
  echo "The project is in $dir"; exit 0
fi

new="$w/projects/.new-$name"
mkdir -p "$w/projects"; rm -rf "$new"; trap 'rm -rf "$new"' EXIT
git init -q -b main "$new"; cd "$new"
cp -R "$tpl/.github" "$tpl/tools" "$tpl/PROGRESS.md" "$tpl/MISTAKES.md" .
cp "$tpl/gitignore" .gitignore; cp "$tpl/gitattributes" .gitattributes
for s in "${stacks[@]}"; do add_language "$s"; done
number() { "$1" --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | sed -n 1p || true; }
for t in ohmyrust playwright blood; do   # GitHub installs the versions that this computer has
  v="$(number "$t")"; [ -z "$v" ] || sed -i "s/^$t=.*/$t=$v/" tools/versions
done
if [ -n "$spec" ]; then python3 -c 'import sys; sys.path.insert(0, sys.argv[1]); import pathlib, spec; spec.write(spec.read(open(sys.argv[2], encoding="utf-8").read()), pathlib.Path("."))' "$bin" "$spec"
else sed "s/<name of the product>/$name/" "$tpl/SPEC.md" > SPEC.md; cp "$tpl/REVIEW.md" .; fi
[ -z "$repo" ] || printf '# %s\n\nMuse is building this from [SPEC.md](SPEC.md). Where the build stands, renewed about once a minute: [muse.md](%s)\n' "$name" "$page" > README.md
git config user.name >/dev/null || git config user.name "Muse"
git config user.email >/dev/null || git config user.email "muse@ohmymuse.invalid"
git add -A; git commit -q -m "chore: start $name"
git config core.hooksPath tools/hooks   # from here on git refuses changes to the spec, its tests and the judge
git switch -q -c "build/$name"
trap - EXIT; mv "$new" "$dir"
connect
echo "The project is in $dir, on the branch build/$name"
