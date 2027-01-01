#!/usr/bin/env bash
# The live save: nothing is lost when the whole computer goes away, and the save never touches the agents' work.
set -uo pipefail
kit="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT
export HOME="$box/home" FAKE_GITHUB="$box/hub" SYNC_HOST="file://$box/hub" SYNC_NO_TOOLS=1 PATH="$box/tools:$PATH"
w="$HOME/workspace"; bin="$w/bin"; mkdir -p "$bin" "$box/tools" "$w/projects"
cp "$kit"/scripts/* "$bin/"; cp "$kit/tests/fake-gh.py" "$box/tools/gh"; cp -R "$kit/library" "$kit/custom-skills" "$w/"
git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
fails=0
ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi; }

gh api user/repos -f name=shop -F private=true >/dev/null
p="$w/projects/shop"; git clone -q "$SYNC_HOST/someone/shop" "$p" 2>/dev/null; cd "$p" || exit 1
mkdir -p tools/hooks tests/acceptance; cp "$kit"/project-template/tools/hooks/* tools/hooks/; cp "$kit/project-template/gitignore" .gitignore
echo one > a.txt; printf '#!/bin/sh\n' > run.sh; chmod +x run.sh; cp "$kit/tests/greeter/SPEC.md" .; echo '- [ ] 01-base' > PROGRESS.md
git add -A; git commit -qm start; git push -q -u origin main; git switch -qc build/shop; git push -q -u origin build/shop; git config core.hooksPath tools/hooks
git worktree add -q -b part/02-login .worktrees/02-login; git worktree add -q -b part/03-done .worktrees/03-done
echo two > .worktrees/02-login/new.txt; echo changed > .worktrees/02-login/a.txt; rm .worktrees/02-login/run.sh; mkdir -p .worktrees/02-login/target; echo big > .worktrees/02-login/target/x
(cd .worktrees/03-done && echo ready > done.txt && git add -A && git commit -qm ready); git merge -q --no-edit part/03-done; git push -q
git -C .worktrees/02-login add new.txt; before="$(git -C .worktrees/02-login status --porcelain)"

"$bin/sync.sh" add shop; "$bin/sync.sh" once; rc=$?
ok "a save works"                                 "[ $rc = 0 ]"
ok "files that are not committed are on GitHub"   "[ \"\$(git show origin/backup/part/02-login:new.txt 2>/dev/null || { git fetch -q; git show origin/backup/part/02-login:new.txt; })\" = two ]"
ok "build output is not"                          "! git cat-file -e origin/backup/part/02-login:target/x 2>/dev/null"
ok "the agent sees no change"                     "[ \"$before\" = \"\$(git -C .worktrees/02-login status --porcelain)\" ]"
ok "the code branch did not move"                 "[ \$(git rev-parse part/02-login) = \$(git rev-parse main) ]"
ok "a save starts no checks"                      "git log -1 --format=%B origin/backup/part/02-login | grep -q 'skip ci'"
ok "muse.md is there"                             "git show origin/muse:muse.md | grep -q '02-hello'"
count() { git ls-remote -q origin | wc -l; git fetch -q; git rev-list --count origin/backup/part/02-login; }
was="$(count)"; "$bin/sync.sh" once; ok "nothing new, nothing sent" "[ \"$was\" = \"\$(count)\" ]"
echo three >> .worktrees/02-login/new.txt; "$bin/sync.sh" once; git fetch -q
ok "each change is one more step, never a force"  "[ \$(git rev-list --count origin/backup/part/02-login) = 3 ] && git show origin/backup/part/02-login:new.txt | grep -q three"
git clone -q "$SYNC_HOST/someone/shop" "$box/other" 2>/dev/null; (cd "$box/other" && git checkout -q backup/part/02-login && echo x > other.txt && git add -A && git commit -qm other && git push -q)
echo four >> .worktrees/02-login/new.txt; "$bin/sync.sh" once; git fetch -q
ok "a save from another computer is kept"         "git log --format=%s origin/backup/part/02-login | grep -q '^other$' && git show origin/backup/part/02-login:new.txt | grep -q four"
truncate -s 96M .worktrees/02-login/big.bin; "$bin/sync.sh" once
ok "a file GitHub refuses is named"               "[[ \"\$(\"$bin/sync.sh\" status)\" == *'too big for GitHub: big.bin'* ]]"
truncate -s 101M .worktrees/02-login/big.bin; git -C .worktrees/02-login add big.bin; "$bin/sync.sh" once; rc=$?
ok "also when an agent has added it already"      "[ $rc = 0 ] && [[ \"\$(\"$bin/sync.sh\" status)\" == *'too big for GitHub: big.bin'* ]]"
git -C .worktrees/02-login rm -q --cached big.bin; rm .worktrees/02-login/big.bin; "$bin/sync.sh" once
ok "and forgotten when it is gone"                "[[ \"\$(\"$bin/sync.sh\" status)\" != *big.bin* ]]"
mkdir .worktrees/02-login/inner && git init -q .worktrees/02-login/inner && (cd .worktrees/02-login/inner && echo i > i && git add -A && git commit -qm i); "$bin/sync.sh" once
ok "a repository inside is named"                 "[[ \"\$(\"$bin/sync.sh\" status)\" == *'repository inside'*inner* ]]"
rm -rf .worktrees/02-login/inner; "$bin/sync.sh" once
touch -d "20 minutes ago" .git/worktrees/02-login/index.lock; touch .git/index.lock; "$bin/sync.sh" once
ok "a lock that a reset left behind is taken away" "[ ! -e .git/worktrees/02-login/index.lock ]"
ok "and not the one of a command at work"         "[ -e .git/index.lock ]"; rm -f .git/index.lock

cd "$HOME" || exit 1; rm -rf "$p"; "$bin/sync.sh" lost > "$box/out" 2>&1
cd "$p" || { cat "$box/out"; exit 1; }
ok "a lost project comes back"                    "[ \$(git branch --show-current) = build/shop ] && [ -f done.txt ]"
ok "with its unfinished files, as they were"      "[ \"\$(cat .worktrees/02-login/new.txt | tr '\n' ' ')\" = 'two three four ' ] && [ \$(cat .worktrees/02-login/a.txt) = changed ] && [ ! -e .worktrees/02-login/run.sh ]"
ok "not committed, as they were"                  "git -C .worktrees/02-login status --porcelain | grep -q new.txt && [ \$(git rev-parse part/02-login) = \$(git rev-parse main) ]"
ok "a finished part stays finished"               "[ ! -e .worktrees/03-done ]"
ok "its hooks work again"                         "[ \$(git config core.hooksPath) = tools/hooks ]"
echo five >> .worktrees/02-login/new.txt; "$bin/sync.sh" once; rc=$?
ok "and the save goes on"                         "[ $rc = 0 ] && git fetch -q && git show origin/backup/part/02-login:new.txt | grep -q five"
touch .git/ohmymuse-half; rm -rf .worktrees/02-login a.txt; was="$(count)"; "$bin/sync.sh" once
ok "a project that came back only in part is not saved" "[ \"$was\" = \"\$(count)\" ]"
cd "$HOME" || exit 1; "$bin/sync.sh" lost >/dev/null 2>&1; cd "$p" || exit 1
ok "but brought back once more"                   "grep -q five .worktrees/02-login/new.txt && [ -e a.txt ] && [ ! -e .git/ohmymuse-half ]"

# the background job: one at a time, and it can be stopped
export SYNC_EVERY=1; "$bin/sync.sh" start; one="$(cat "$w/.ohmymuse/sync/pid")"; "$bin/sync.sh" start
ok "it runs once in the background"               "[ $one = \$(cat $w/.ohmymuse/sync/pid) ] && [[ \"\$('$bin/sync.sh' status)\" == *'is running'* ]]"
echo six >> .worktrees/02-login/new.txt; for _ in $(seq 20); do sleep 1; git fetch -q; grep -q six <<<"$(git show origin/backup/part/02-login:new.txt)" && break; done
ok "it saves by itself"                           "git show origin/backup/part/02-login:new.txt | grep -q six"
"$bin/sync.sh" stop; ok "it stops"                "[[ \"\$('$bin/sync.sh' status)\" == *'NOT running'* ]]"

# the hook: silent while there is nothing to do, awake when a build stands still, and not every minute
cat > "$box/runtime.sh" <<'R'
log() { :; }; silent() { echo "SILENT $1"; }; wake() { echo "WAKE $1 $2"; }
R
export HATCH_HOOK_RUNTIME="$box/runtime.sh" HATCH_HOOK_STATE_DIR="$box/state"; hook() { bash "$bin/keep-going.sh"; }
sed -n '1,/^## Files/p' "$kit/tests/greeter/SPEC.md" | sed '$d' > SPEC.md; git commit -qam x --no-verify
mkdir -p "$w/briefs/shop"; export HATCH_HOOK_DRY_RUN=1; out="$(hook)"; ok "a build that stands still wakes an agent" "[[ '$out' == WAKE*shop* ]]"
ok "a dry run changes nothing"                    "[ ! -e $box/state/last ]"
export HATCH_HOOK_DRY_RUN=0; hook >/dev/null; ok "only once in 20 minutes" "[[ \"\$(hook)\" == SILENT*short* ]]"
touch "$w/.ohmymuse/paused-shop"; ok "never for a paused build" "[[ \"\$(hook)\" == SILENT*waiting* ]]"
"$bin/sync.sh" stop

echo; [ "$fails" = 0 ] && echo "The live save works." || { echo "$fails failed"; exit 1; }
