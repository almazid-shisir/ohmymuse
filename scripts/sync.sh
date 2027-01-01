#!/usr/bin/env bash
# Saves every project to its own private GitHub repository about once a minute, finished or not.
#   sync.sh start                start saving in the background, when it is not running
#   sync.sh once [project]       save now
#   sync.sh status               when each project was last saved, and what could not be saved
#   sync.sh add <project>        start saving a project that already has a GitHub repository
#   sync.sh forget <project>     stop saving it, for example before you delete its folder
#   sync.sh restore <owner/name> bring a project to this computer, with its worktrees and unfinished files
#   sync.sh lost                 restore the projects on the list whose folder is gone
# Each worktree goes to the branch backup/<its branch>. The code branches and the files of the agents are
# never touched. The branch "muse" holds muse.md, the page that says where the build stands, and the list
# of installed tools. None of these pushes starts GitHub Actions.
set -uo pipefail
export HOME="${HOME:-/home/hatch}"
w="$HOME/workspace"; bin="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ ! -f "$w/bin/rehydrate.sh" ] || source "$w/bin/rehydrate.sh"
state="$w/.ohmymuse/sync"; list="$w/.ohmymuse/projects.tsv"; mkdir -p "$state" "$HOME/.cache/locks" "$w/projects"; touch "$list"
export GIT_TERMINAL_PROMPT=0 GIT_OPTIONAL_LOCKS=0
big=$((95 * 1024 * 1024))   # GitHub refuses files over 100 MB
half=.git/ohmymuse-half     # a project that was not brought back completely: nothing of it is saved, and it is brought back again

# Git without the project's own hooks: they guard the code branches, and these pushes never touch those.
g() { git -c core.hooksPath=/dev/null -c gc.auto=0 "$@"; }
send() { timeout 180 git -c core.hooksPath=/dev/null push -q origin "$1:refs/heads/$2" 2>&1; }

snapshot() { # <tree> <head or nothing> <parent or nothing> <message>
  local parents=(); [ -z "$3" ] || parents+=(-p "$3")
  if [ -n "$2" ] && { [ -z "$3" ] || ! g merge-base --is-ancestor "$2" "$3" 2>/dev/null; }; then parents+=(-p "$2"); fi
  GIT_AUTHOR_NAME="Muse live save" GIT_AUTHOR_EMAIL="save@ohmymuse.invalid" GIT_COMMITTER_NAME="Muse live save" \
    GIT_COMMITTER_EMAIL="save@ohmymuse.invalid" g commit-tree "$1" "${parents[@]}" -m "$4"
}
push_tree() { # <remote branch> <tree> <head or nothing> <message>: add one snapshot on top of what GitHub has
  local ref="refs/ohmymuse/saved/$1" last commit out
  last="$(g rev-parse -q --verify "$ref" || true)"
  if [ -n "$last" ] && [ "$(g rev-parse "$last^{tree}")" = "$2" ] && { [ -z "$3" ] || g merge-base --is-ancestor "$3" "$last"; }; then return 0; fi
  for _ in 1 2 3; do
    commit="$(snapshot "$2" "$3" "$last" "$4")" || return 1
    if out="$(send "$commit" "$1")"; then g update-ref "$ref" "$commit"; return 0; fi
    # Another computer or an earlier run saved more. Go on from there, and never overwrite it.
    timeout 180 git -c core.hooksPath=/dev/null -c gc.auto=0 fetch -q origin "+refs/heads/$1:$ref" 2>/dev/null || break
    last="$(g rev-parse "$ref")"
  done
  echo "${out:-the push failed}" | tail -3; return 1
}

save_tree() { # <folder>: save one worktree. Prints what could not be saved.
  local dir="$1" top branch head tree index f size skip=() rc=0
  cd "$dir" || return 1
  top="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"
  head="$(g rev-parse -q --verify HEAD)" || return 0
  branch="$(git branch --show-current)"; [ -n "$branch" ] || branch="detached-$(basename "$dir")"
  while IFS= read -r -d '' f; do
    size="$(stat -c %s -- "$f" 2>/dev/null || echo 0)"
    [ "$size" -le "$big" ] || { skip+=(":(exclude,top,literal)$f"); echo "too big for GitHub: $f"; }
  done < <({ git ls-files -z -o -m --exclude-standard --full-name; git diff --cached --name-only --no-renames --diff-filter=d -z; } 2>/dev/null | sort -zu)
  index="$(mktemp "$state/index.XXXXXX")"; cp "$(git rev-parse --path-format=absolute --git-path index)" "$index" 2>/dev/null || rm -f "$index"
  for f in "${skip[@]}"; do GIT_INDEX_FILE="$index" g update-index --force-remove -- "${f#*)}"; done   # one that an agent has added already
  if GIT_INDEX_FILE="$index" g add -A -- . "${skip[@]}" 2>/dev/null && tree="$(GIT_INDEX_FILE="$index" g write-tree)"; then
    GIT_INDEX_FILE="$index" g ls-files -s | awk '$1 == 160000 {print "a repository inside the project is not saved: " $4}'
    push_tree "backup/$branch" "$tree" "$head" "save: $branch [skip ci]

Branch: $branch
Folder: $(realpath --relative-to="$top" "$dir")
Head: $head" || rc=1
  else echo "the files could not be read"; rc=1; fi
  rm -f "$index" "$index.lock"; return $rc
}

save_page() { # <project>: muse.md and the list of tools, on the branch "muse"
  local p="$1" index tree blob f
  cd "$w/projects/$p" || return 0
  index="$(mktemp -u "$state/index.XXXXXX")"
  put() { blob="$(g hash-object -w --stdin)" && GIT_INDEX_FILE="$index" g update-index --add --cacheinfo "100644,$blob,$1"; }
  "$bin/next.py" --page "$w/projects/$p" 2>/dev/null | put muse.md || return 0
  for f in pixi-global/pixi.toml pixi-global/pixi.lock node-tools/package.json node-tools/package-lock.json .ohmymuse/tools.tsv; do
    [ ! -s "$w/$f" ] || put "environment/$(basename "$f")" < "$w/$f"
  done
  tree="$(GIT_INDEX_FILE="$index" g write-tree)"; rm -f "$index"
  push_tree muse "$tree" "" "muse.md: where the build stands [skip ci]"
}

save_project() { # <project>
  local p="$1" dir="$w/projects/$1" out="" rc=0 t
  [ -e "$dir/.git" ] && [ ! -e "$dir/$half" ] || return 0
  cd "$dir" || return 1
  # A reset in the middle of a git command leaves its lock behind, and every later command stops at it. None runs for ten minutes.
  find .git -name objects -prune -o -name '*.lock' -mmin +10 -exec rm -f {} + 2>/dev/null
  if ! git remote get-url origin >/dev/null 2>&1; then echo "no GitHub repository yet" > "$state/$p.err"; return 0; fi
  while IFS= read -r t; do
    [ ! -d "$t" ] || out+="$(save_tree "$t")" || rc=1
    [ -z "$out" ] || out+=$'\n'
  done < <(git worktree list --porcelain | sed -n 's/^worktree //p')
  out+="$(save_page "$p")" || rc=1
  out="$(sed '/^$/d' <<<"$out")"
  if [ -n "$out" ]; then echo "$out" > "$state/$p.err"; else rm -f "$state/$p.err"; fi
  if [ $rc = 0 ]; then date +%s > "$state/$p.ok"; rm -f "$state/$p.fails"
  else echo $(( $(cat "$state/$p.fails" 2>/dev/null || echo 0) + 1 )) > "$state/$p.fails"; fi
  return $rc
}

restore() { # <owner/name>
  local repo="$1" name="${1##*/}" dir ref commit branch folder head t
  dir="$w/projects/$name"
  [ ! -e "$dir" ] || [ -e "$dir/$half" ] || { echo "$dir is already here" >&2; return 1; }
  rm -rf "$dir.new"; git clone -q "${SYNC_HOST:-https://github.com}/$repo" "$dir.new" || { rm -rf "$dir.new"; echo "could not clone $repo" >&2; return 1; }
  touch "$dir.new/$half"; rm -rf "$dir"; mv "$dir.new" "$dir"; cd "$dir" || return 1
  [ ! -d tools/hooks ] || git config core.hooksPath tools/hooks
  while read -r ref; do
    commit="$(git rev-parse "$ref")"; t="$(git log -1 --format=%B "$commit")"
    branch="$(sed -n 's/^Branch: //p' <<<"$t")"; folder="$(sed -n 's/^Folder: //p' <<<"$t")"; head="$(sed -n 's/^Head: //p' <<<"$t")"
    [ -n "$head" ] || continue
    git update-ref "refs/ohmymuse/saved/${ref#origin/}" "$commit"
    if [ "$folder" != . ]; then
      # A part that was merged with nothing left over stays finished.
      if [ "$(git rev-parse "$head^{tree}")" = "$(git rev-parse "$commit^{tree}")" ] &&
         [ -n "$(git for-each-ref --format='%(refname)' --contains "$head" refs/remotes/origin/main 'refs/remotes/origin/build/*')" ]; then continue; fi
      git worktree add -q -B "$branch" "$folder" "$head" || continue
    elif [[ "$branch" == detached-* ]]; then git checkout -q "$head"
    else git checkout -q -B "$branch" "$head"; fi
    git rev-parse -q --verify "origin/$branch" >/dev/null && git branch -q --set-upstream-to "origin/$branch" "$branch" 2>/dev/null
    (cd "$folder" && git checkout -q --no-overlay "$commit" -- . && git reset -q)   # the unfinished files, not committed, as they were
    echo "restored $branch in $folder"
  done < <(git for-each-ref --format='%(refname:short)' refs/remotes/origin/backup/)
  if [ -f SPEC.md ] && [ "$(git branch --show-current)" = main ]; then   # lost before its first save
    git switch -q "build/$name" 2>/dev/null || git switch -q -c "build/$name"
  fi
  grep -q "^$name	" "$list" || printf '%s\t%s\n' "$name" "$repo" >> "$list"
  rm -f "$half"
  if git cat-file -e origin/muse:environment/tools.tsv 2>/dev/null; then
    git show origin/muse:environment/tools.tsv | cat - "$w/.ohmymuse/tools.tsv" 2>/dev/null | sort -u -k1,1 > "$state/tools.new" && mv "$state/tools.new" "$w/.ohmymuse/tools.tsv"
    [ -n "${SYNC_NO_TOOLS:-}" ] || "$bin/add-tool.sh" --again
  fi
  echo "The project $name is back in $dir"
}

names() { cut -f1 "$list"; }
running() { [ -s "$state/pid" ] && tr '\0' ' ' 2>/dev/null < "/proc/$(cat "$state/pid")/cmdline" | grep 'sync\.sh loop' >/dev/null; }   # after a reset the number can belong to another program
case "${1:-}" in
  start)
    running || { setsid "$0" loop >/dev/null 2>&1 </dev/null & echo $! > "$state/pid"; } ;;
  stop) ! running || kill "$(cat "$state/pid")"; rm -f "$state/pid" ;;
  loop) while :; do "$0" once >/dev/null 2>&1; sleep "${SYNC_EVERY:-60}"; done ;;
  once)
    exec 7>"$HOME/.cache/locks/sync.lock"
    flock -w "${SYNC_WAIT:-0}" 7 || { echo "another save is running"; exit 0; }
    rc=0; for p in ${2:-$(names)}; do (save_project "$p") || rc=1; done; exit $rc ;;
  status)
    now="$(date +%s)"
    for p in $(names); do
      if [ -s "$state/$p.ok" ]; then echo "$p: saved $(( (now - $(cat "$state/$p.ok")) / 60 )) minutes ago"; else echo "$p: not saved yet"; fi
      [ ! -s "$state/$p.err" ] || sed 's/^/    /' "$state/$p.err"
    done
    running && echo "The live save is running" || echo "The live save is NOT running. Start it with: sync.sh start" ;;
  add)
    [ -d "$w/projects/${2:-}/.git" ] || { echo "there is no project ${2:-}" >&2; exit 1; }
    repo="$(git -C "$w/projects/$2" remote get-url origin 2>/dev/null | sed -E 's#\.git$##; s#^.*[/:]([^/:]+/[^/:]+)$#\1#')"
    [ -n "$repo" ] || { echo "$2 has no GitHub repository" >&2; exit 1; }
    "$0" forget "$2"; printf '%s\t%s\n' "$2" "$repo" >> "$list" ;;
  forget) awk -F'\t' -v p="${2:?which project}" '$1 != p' "$list" > "$list.new" && mv "$list.new" "$list" ;;
  restore) [ -n "${2:-}" ] || { echo "which repository? sync.sh restore <owner/name>" >&2; exit 2; }; restore "$2" ;;
  lost) while IFS=$'\t' read -r p repo; do { [ -e "$w/projects/$p" ] && [ ! -e "$w/projects/$p/$half" ]; } || restore "$repo" || true; done < <(cat "$list") ;;
  -h|--help) sed -n '2,13s/^# \{0,1\}//p' "$0" ;;
  *) sed -n '2,13s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
