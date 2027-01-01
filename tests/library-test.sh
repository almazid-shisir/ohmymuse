#!/usr/bin/env bash
# Checks the copies of other people's work: still the original, and named with author, version and licence.
# Usage: tests/library-test.sh [--offline]     --offline leaves out the comparison with the originals
# shellcheck disable=SC2034,SC2088  # variables are read by eval, and the paths with ~ are texts to search for
set -uo pipefail
kit="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"; cd "$kit" || exit 1
fails=0
ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi; }

[ "${1:-}" = --offline ] || ok "every copy matches its original" 'bash scripts/update-library.sh --check'
n=0
while read -r _ target repo commit _; do
  n=$((n+1)); row="$(grep -F "$repo" library/README.md | grep -F "${commit:0:7}")"
  ok "$target: author and version are named" '[ -n "$row" ]'
  ok "$target: has its licence" 'ls "$target"/LICENSE* >/dev/null 2>&1 || grep -q "^license:" "$target/SKILL.md"'
done < <(grep -E '^(copy|pick) [a-z]' scripts/update-library.sh)
ok "all of them were looked at ($n)" '[ "$n" -ge 12 ]'

# The Work Rules in AGENTS.md are the original but for the two places named in library/README.md.
flat() { sed -E 's/^#+ //; s/:$//' | tr -s '[:space:]' ' '; }
awk '/^```/ {inside = !inside; next} inside' library/ai-rulebook/rules/work-rules.md | sed '1,4d' | flat > /tmp/$$.one
sed -n '/^How each task goes:/,/^<!-- ohmymuse end/p' native-files/AGENTS.md | sed '$d' | flat |
  sed 's/ A `SPEC\.md` that I attached is my approval for everything in it\.//; s/answer, and wait for the answers/answer, using the question tool, and wait for the answers/' > /tmp/$$.two
ok "the Work Rules are complete" 'cmp /tmp/$$.one /tmp/$$.two'
rm -f /tmp/$$.one /tmp/$$.two

# The prompt for Muse stands in three places.
prompt() { awk '/^```/ {inside = 0} inside; /^```text/ {inside = 1}' "$1" | awk '/^Build the product/ {on = 1} on; /says FINISHED/ {exit}'; }
for f in README.md README.bn.md; do
  ok "$f has the prompt of the Claude skill" '[ -n "$(prompt "$f")" ] && [ "$(prompt "$f")" = "$(prompt claude-skill/muse-architect/SKILL.md)" ]'
done
ok "the ZIP for Claude holds the same skill. Make it again: python3 -m zipfile -c claude-skill/muse-architect.zip claude-skill/muse-architect" \
  'python3 -c "import sys, zipfile; sys.stdout.buffer.write(zipfile.ZipFile(\"claude-skill/muse-architect.zip\").read(\"muse-architect/SKILL.md\"))" | cmp -s - claude-skill/muse-architect/SKILL.md'

# The user allows all websites at once, at the start. A forgotten one would stop a build later, and one too many is a card for
# nothing. Each page has its list on one line, and no other name with a dot in it belongs on that line.
sites() { grep -F conda.anaconda.org "$1" | grep -oE '[a-z0-9-]+(\.[a-z0-9-]+)+' | sort -u; }
for f in README.md README.bn.md claude-skill/muse-architect/SKILL.md; do
  differ="$(diff <(bash scripts/websites.sh --list | xargs -n1 | sort -u) <(sites "$f") | grep '^[<>]' | xargs)"
  ok "$f names the websites of the kit, and no other${differ:+ (< is missing, > is too much: $differ)}" '[ -z "$differ" ]'
done

# Every file that our own pages send an agent to is there.
for f in $(grep -rhoE '~/workspace/(library|custom-skills)/[A-Za-z0-9_./-]+\.md' native-files custom-skills/beast-build library/muse.md scripts claude-skill | sort -u); do
  t="${f#\~/workspace/}"; case "$t" in custom-skills/blood/*) continue ;; esac   # comes with Blood itself
  ok "$t exists" '[ -f "$t" ]'
done
for s in $(grep -rhoE '~/workspace/(bin|ohmymuse/scripts)/[a-z-]+\.(sh|py)' native-files custom-skills/beast-build library/muse.md claude-skill README.md README.bn.md docs | sort -u); do
  ok "$s exists" '[ -f "scripts/$(basename "$s")" ]'
done

# Every link on the pages for people leads to something that is there.
for f in README.md README.bn.md docs/*.md; do
  for l in $(grep -oE '\]\([^)#]+' "$f" | cut -c3- | grep -vE '^https?:' | sort -u); do
    ok "$f: the link to $l works" '[ -e "$(dirname "$f")/$l" ]'
  done
done
echo; [ "$fails" = 0 ] && echo "The library is in order." || { echo "$fails failed"; exit 1; }
