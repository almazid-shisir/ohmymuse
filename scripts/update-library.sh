#!/usr/bin/env bash
# Copies other people's workflows and skills into this kit, word for word, from fixed versions.
# Usage: update-library.sh            copy again, after you changed a version below
#        update-library.sh --check    build the copies in a scratch folder and compare them with the kit
# What was left out or changed is written here and explained in library/README.md.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
out="$root"; [ "${1:-}" != --check ] || { out="$work/out"; mkdir -p "$out"; }

fetch() { # <owner/repo> <commit>. Prints the folder.
  local d="$work/src/${1//\//_}"
  if [ ! -d "$d" ]; then
    git init -q "$d"
    git -C "$d" fetch -q --depth 1 "https://github.com/$1" "$2"
  fi
  echo "$d"
}
copy() { # <target> <owner/repo> <commit> <folder in the repo> [left out...]
  local to="$out/$1" repo="$2" commit="$3" from="$4" src x skip=(); shift 4
  for x in "$@"; do skip+=(":(exclude,glob)$x"); done
  src="$(fetch "$repo" "$commit")"
  [ ! -f "$to/skill.yaml" ] || cp "$to/skill.yaml" "$work/keep.yaml"
  rm -rf "$to"; mkdir -p "$to"
  if [ "$from" = . ]; then from=""; else from=":$from"; fi
  git -C "$src" archive "$commit$from" -- . "${skip[@]}" | tar -x -C "$to"
  [ -e "$to/LICENSE" ] || [ -e "$to/LICENSE.txt" ] || git -C "$src" show "$commit:LICENSE" > "$to/LICENSE" 2>/dev/null || rm -f "$to/LICENSE"
  [ ! -f "$work/keep.yaml" ] || mv "$work/keep.yaml" "$to/skill.yaml"
}

pick() { # <target> <owner/repo> <commit> <file...>: single files and the licence
  local to="$out/$1" src commit="$3" f; src="$(fetch "$2" "$3")"; shift 3
  rm -rf "$to"; mkdir -p "$to"
  for f in LICENSE "$@"; do git -C "$src" show "$commit:$f" > "$to/$(basename "$f")"; done
}

# Workflows. Muse reads these by path, so they do not fill its list of skills.
copy library/pstack cursor/plugins 6806285baa693aa11896f68bdb1b9d12d54ff779 pstack \
  'assets/**' 'automations/**' 'plugin.json' 'docs/guide/images/**' 'skills/statechart/scripts/test/**' \
  'skills/setup-pstack/**' 'skills/make-bot-ui/**' 'skills/ketchup-video/**'
copy library/superpowers obra/superpowers 522986dabe61efd8bee711a6ffe30df679cf6195 skills \
  'diagnosing-superpowers/**' 'dispatching-parallel-agents/**' 'executing-plans/**' 'finishing-a-development-branch/**' \
  'receiving-code-review/**' 'requesting-code-review/**' 'subagent-driven-development/**' 'using-git-worktrees/**' \
  'using-superpowers/**' 'writing-plans/**' 'writing-skills/**'
copy library/ai-rulebook anefzaoui/ai-rulebook 77446639b33d0d2eb952c990d43f4c13ed848109 . \
  .gitignore 'assets/**' 'kit/**' 'toolbox/**' prompts.md agents/roles/security-reviewer.md

pick library/gsd gsd-build/get-shit-done bdcaab2c752d9a33a1a1ca9acf3a3c81fb991815 get-shit-done/workflows/spike.md
pick library/ralph snarktank/ralph 6c53cb0b831ebe8739c6a003e22af14902d8b0b5 prompt.md

# The owner asked for no security rules on top of the agent's own, so these lines go.
book="$out/library/ai-rulebook"
sed -i '/^Secrets$/,/^$/d' "$book/agents/common.md"
sed -i '/roles\/security-reviewer\.md/d' "$book/agents/README.md"

perl -0pi -e 's/ \[Security reviewer\]\(agents\/roles\/security-reviewer\.md\)\n  fits any outside contribution: [^\n]*\n/\n/' "$book/beyond-code.md"

# Claude gets spec-forge as one folder, so it carries its own copy of two pages.
mkdir -p "$out/brain1/spec-forge/references"
cp "$out/library/superpowers/brainstorming/SKILL.md" "$out/brain1/spec-forge/references/brainstorming.md"
cp "$book/checks.md" "$out/brain1/spec-forge/references/checks.md"

# Skills for one kind of work. skill.yaml is ours: Muse needs it to know when to load the skill.
copy custom-skills/ohmyrust agnogad/ohmyrust 2b9630b6db5f7510e5e40d2660217bc18c85355f skills/ohmyrust
copy custom-skills/frontend-design anthropics/skills 719bc4d770751e89b8937629f83a2f87bcdef070 skills/frontend-design
copy custom-skills/vercel-react-best-practices vercel-labs/agent-skills 18e8440f8e9eebe072fe1617bf19af957e942a97 skills/react-best-practices
copy custom-skills/supabase-postgres-best-practices supabase/agent-skills c9be0e931b7930f7d02126d04774d904c381e7d7 skills/supabase-postgres-best-practices
copy custom-skills/e2e-testing-patterns wshobson/agents 6bd882757248cbe78282d8625b61fec169bf3045 plugins/developer-essentials/skills/e2e-testing-patterns
copy custom-skills/find-docs upstash/context7 b289978345e11765b8e84b1875c701c222ccfee3 skills/find-docs
copy custom-skills/bloodwright raihankhan-rk/bloodwright 3e431a4ed60d83557e316b2ceee573822008fb53 skills/bloodwright
copy custom-skills/python-pro Jeffallan/claude-skills 2a775921812cc1621a104c29adc2a72d0d243b9d plugin/skills/python-pro

[ "$out" != "$root" ] || { echo "Copied. Look at git diff, then run tests/library-test.sh."; exit 0; }
bad=0
for d in "$out"/library/*/ "$out"/brain1/spec-forge/references/ "$out"/custom-skills/*/; do
  rel="${d#"$out"/}"
  diff -r -x skill.yaml "$d" "$root/$rel" || bad=1
done
[ "$bad" = 0 ] || { echo "These copies differ from the originals (<)." >&2; exit 1; }
echo "Every copy matches its original."
