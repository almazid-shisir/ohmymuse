#!/usr/bin/env bash
# Checks the briefs: each subagent gets everything it needs in one file, and nothing is left open.
set -uo pipefail
kit="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export HOME OHMYMUSE_KIT="$kit"; HOME="$(mktemp -d)"; trap 'rm -rf "$HOME"' EXIT
bad=0; n=0
ok() { n=$((n+1)); echo "ok    $*"; }
fail() { bad=$((bad+1)); echo "FAIL  $*"; }
has() { [[ "$2" == *"$3"* ]] && ok "$1" || fail "$1: no \"$3\""; }
lacks() { [[ "$2" != *"$3"* ]] && ok "$1" || fail "$1: found \"$3\""; }
brief() { python3 "$kit/scripts/brief.py" "$@"; }
path() { sed -E 's/^Read ([^ ]+) before.*/\1/' <<<"$1"; }
text() { cat "$(path "$1")"; }

w="$HOME/workspace"; mkdir -p "$w/projects" "$w/bin"; cp -R "$kit/project-template" "$w/"
git config --global user.name t; git config --global user.email t@t
export UV_CACHE_DIR="${UV_CACHE_DIR:-/tmp/uv-cache}"
bash "$kit/scripts/new-project.sh" greeter --spec "$kit/tests/greeter/SPEC.md" --local >/dev/null || { echo "FAIL  no project"; exit 1; }
cd "$w/projects/greeter" || exit 1
printf '[package]\nname = "x"\n' > Cargo.toml; git add -A; git commit -qm rust --no-verify

git switch -q main; has "nothing is built on main" "$(brief build 02-hello 2>&1)" "git switch build/"; git switch -q build/greeter
line="$(brief build 02-hello)"; b="$(text "$line")"
has "one line starts the agent"          "$line" "before anything else. It is your whole task."
has "it says when it has started"        "$b" "touch $(path "$line" | sed 's/\.md$/.started/')"
has "goal from the spec"                 "$b" "a greeting with their name"
has "the part's own rules"               "$b" 'then it prints `Hello, Ada!`'
has "neighbours and their files"         "$b" '03-bye (python/app/bye.py'
has "files it may edit"                  "$b" "It may edit: python/app/hello.py"
has "the rulebook's common rules"        "$b" "Three failed rounds of the same check"
has "the rulebook's voice"               "$b" "Answer first: result, then evidence"
has "pstack's worker rules"              "$b" "You are working for the operator"
has "this kit's overlay"                 "$b" "heavy.sh"
has "smallest change"                    "$b" "Make the smallest change that meets the task"
has "the review checklist"               "$b" "someone is greeted by a wrong name"
has "Rust work reads ohmyrust"           "$b" "custom-skills/ohmyrust/SKILL.md"
has "Python work reads python-pro"       "$b" "custom-skills/python-pro/SKILL.md"
has "the report has a file"              "$b" "02-hello-build-1.report.md"
has "the last line is the task"          "$(tail -2 <<<"$b")" "Build part \`02-hello\`"
has "a test that hangs is stopped"       "$b" "heavy.sh timeout 1800 bash tests/acceptance/02-hello/run.sh"
has "no code made for the test"          "$b" "Do not special-case tests to make them pass."
has "the spec wins over a wrong test"    "$b" "the spec takes priority"
has "and saying so is a good result"     "$b" "That is an acceptable outcome."
has "each claim needs an output"         "$b" "check each claim against the output of a command"
has "the report answers REVIEW.md"       "$b" "are the lines of REVIEW.md, not this list"
lacks "no merge while the spec is the same" "$b" "are newer on"
lacks "no slot left open"                "$b" "{GOAL}"
lacks "no rules about secrets"           "$b" "Never dump the environment"
[ "$(git -C .worktrees/02-hello branch --show-current)" = part/02-hello ] && ok "own worktree and branch" || fail "own worktree and branch"
echo half > .worktrees/02-hello/half.txt
has "a stopped part goes on where it was" "$(text "$(brief build 02-hello)")" "already holds work from a run that stopped"
printf 'BLOCKED\nno network\n' > "$w/briefs/greeter/02-hello-build-1.report.md"; echo "use the mirror" > "$w/briefs/greeter/02-hello.note"
b="$(text "$(brief build 02-hello)")"
has "earlier reports are named"          "$b" "02-hello-build-1.report.md"
has "what the user said is there"        "$b" "use the mirror"
printf '# First check\n\n## What the build must know\n\n- idna works here: 3.10\n\n## How the build will go\n' > FIRST-CHECK.md; git add -A; git commit -qm check --no-verify
has "what the first check found out"     "$(text "$(brief build 03-bye)")" "idna works here: 3.10"

(cd .worktrees/02-hello && git add -A && git commit -qm hello --no-verify)
r="$(text "$(brief review 02-hello)")"
has "review names the commit"            "$r" "$(git rev-parse part/02-hello)"
has "review changes nothing"             "$r" "Change no files that git tracks."
has "its verdict stands in line 1"       "$r" "Line 1 is MERGE, CHANGES NEEDED, BLOCKED or FLAGGED"
v="$(text "$(brief verify 02-hello)")"
has "verify lists each claim"            "$v" '(2) When the name is missing'
lacks "a tester writes no tests"         "$v" "Write the failing test first"
has "fix asks what is wrong"             "$(brief fix 02-hello 2>&1)" "say what is wrong"

s="$(text "$(brief scout skills GOAL="find the skills that help")")"
has "a scout looks for skills"           "$s" "deep-research-skill-finder/SKILL.md"
has "it may come back with nothing"      "$s" "nothing fits"
has "its verdict stands in line 1"       "$s" "Line 1 is PASS or FLAGGED."
has "it installs nothing"                "$s" 'never with `npx skills add`'
lacks "no slot of a scout is left open"  "$s" "{CONTEXT}"
d="$w/briefs/greeter/skills/acme-greetings"; mkdir -p "$d"; echo "Say it warmly." > "$d/SKILL.md"
echo '{"source": "acme/skills@greetings", "commit": "1", "for": ["02-hello"], "why": "how to greet"}' > "$d/skill.json"
for kind in build review; do
    has "a found skill is in the $kind brief of its part" "$(text "$(brief $kind 02-hello)")" "$d/SKILL.md (from acme/skills@greetings): how to greet"
done
lacks "and not in those of other parts"  "$(text "$(brief build 03-bye)")" "acme-greetings"
lacks "a tester works without it"        "$(text "$(brief verify 02-hello)")" "acme-greetings"
has "fix carries the bug"                "$(text "$(brief fix 02-hello GOAL="hello is said to everyone")")" "hello is said to everyone"
has "merge"                              "$(text "$(brief merge 02-hello)")" "Merge build/greeter into part/02-hello"
has "the last part builds the whole"     "$(text "$(brief build goal)")" "write README.md"
t="$(text "$(brief trial risk-1 GOAL="answer this: is it fast?")")"
has "a trial has its question"           "$t" "answer this: is it fast?"
has "and its own folder"                 "$t" "$w/trials/greeter/risk-1"
has "and Lex Christopherson's method"    "$t" "library/gsd/spike.md"
has "a missing slot is named"            "$(brief web-researcher GOAL=x 2>&1)" 'BUDGET="..."'
has "an unknown row is refused"          "$(brief wizard 2>&1)" "there is no row called wizard"
one="$(head -1 "$(path "$(brief review 02-hello)")")"; echo merged > other.txt; git add -A; git commit -qm other --no-verify; git -C .worktrees/02-hello merge -q --no-edit build/greeter
two="$(head -1 "$(path "$(brief review 02-hello)")")"
[ "$(grep -o '"change": "[^"]*"' <<<"$one")" = "$(grep -o '"change": "[^"]*"' <<<"$two")" ] && [ "$one" != "$two" ] && ok "a merged base is not a new change" || fail "a merged base is not a new change: $one $two"

echo >> SPEC.md; git add -A; git commit -qm spec --no-verify
for kind in build fix; do
    has "a newer spec comes into the folder before the $kind" "$(tail -1 "$(path "$(brief $kind 02-hello GOAL=x)")")" "run \`git merge build/greeter\`, with PROGRESS.md"
done
lacks "a reviewer merges nothing"        "$(text "$(brief review 02-hello)")" "are newer on"

for page in "$kit"/library/ai-rulebook/agents/roles/[a-z]*.md; do
  row="$(basename "$page" .md)"; args=()
  for s in $(grep -oE '^\| `\{[A-Z_]+\}`' "$page" | grep -oE '[A-Z_]+'); do args+=("$s=filled-$s"); done
  b="$(text "$(brief "$row" "${args[@]}")")"
  for a in "${args[@]}"; do [[ "$b" == *"${a#*=}"* || "$b" != *"{${a%%=*}}"* ]] || fail "$row: slot ${a%%=*} is open"; done
done
ok "every row of the rulebook gives a brief"

echo; [ "$bad" = 0 ] && echo "All $n checks passed." || { echo "$bad failed"; exit 1; }
