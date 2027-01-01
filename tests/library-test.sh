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

# The prompt for Muse stands in two places.
prompt() { awk '/^```/ {inside = 0} inside; /^```text/ {inside = 1}' "$1" | awk '/^Build the product/ {on = 1} on; /says FINISHED/ {exit}'; }
ok "the README has the prompt of the Claude skill" '[ -n "$(prompt README.md)" ] && [ "$(prompt README.md)" = "$(prompt claude-skill/muse-architect/SKILL.md)" ]'
ok "the ZIP for Claude holds the same skill. Make it again: python3 -m zipfile -c claude-skill/muse-architect.zip claude-skill/muse-architect" \
  'python3 -c "import sys, zipfile; sys.stdout.buffer.write(zipfile.ZipFile(\"claude-skill/muse-architect.zip\").read(\"muse-architect/SKILL.md\"))" | cmp -s - claude-skill/muse-architect/SKILL.md'

# The user allows all websites at once, at the start. A forgotten one would stop a build later.
for h in $(sed -n '/^hosts="/,/"$/p' scripts/bootstrap.sh | tr -d '"' | sed 's/^hosts=//'); do
  ok "$h is in both lists of websites" 'grep -qF "\`$h\`" README.md && grep -qE "[ ,]${h//./\\.}[,.]" claude-skill/muse-architect/SKILL.md'
done

# Every file that our own pages send an agent to is there.
for f in $(grep -rhoE '~/workspace/(library|custom-skills)/[A-Za-z0-9_./-]+\.md' native-files custom-skills/beast-build library/muse.md scripts claude-skill | sort -u); do
  t="${f#\~/workspace/}"; case "$t" in custom-skills/blood/*) continue ;; esac   # comes with Blood itself
  ok "$t exists" '[ -f "$t" ]'
done
for s in $(grep -rhoE '~/workspace/bin/[a-z-]+\.(sh|py)' native-files custom-skills/beast-build library/muse.md claude-skill README.md | sort -u); do
  ok "$(basename "$s") exists" '[ -f "scripts/$(basename "$s")" ]'
done
echo; [ "$fails" = 0 ] && echo "The library is in order." || { echo "$fails failed"; exit 1; }
