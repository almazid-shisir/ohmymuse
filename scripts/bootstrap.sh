#!/usr/bin/env bash
# Sets up a Muse computer in one command. Safe to run again: it goes on where it stopped.
# The environment comes first, all of it under $HOME, because a reset wipes everything else.
#   --repair             put back only what is missing, and keep every file that is there
#   --update             move every tool to its newest version. A version that does not run is not kept.
#   --tested-versions    move every tool to the version this kit was tested with, instead of the newest
#   --no-login           do not start the logins of GitHub and Context7
#   --skip-native-files  leave ~/AGENTS.md and the other files of Muse alone
#   --light              without Blood, Context7 and the browsers
set -euo pipefail
kit="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export HOME="${HOME:-/home/hatch}" USER="${USER:-$(id -un 2>/dev/null || echo root)}"
w="$HOME/workspace"; state="$w/.ohmymuse"

repair=0; update=0; tested=0; login=1; native=1; light=0
for arg in "$@"; do
  case "$arg" in
    --repair) repair=1 ;; --update) update=1 ;; --tested-versions) tested=1; update=1 ;;
    --no-login) login=0 ;; --skip-native-files) native=0 ;; --light) light=1 ;;
    -h|--help) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echo "Unknown flag: $arg. See --help" >&2; exit 2 ;;
  esac
done
case "$kit/" in "$HOME/"*) ;; *)
  echo "ERROR: the kit is in $kit. Put it in ~/workspace/ohmymuse, because a reset wipes everything outside $HOME." >&2; exit 1 ;;
esac

step() { echo "==> [$1/8] $2"; }
note() { echo "    $*"; }
later() { echo "    NOT INSTALLED: $1. ready.sh tries again. $2"; echo "$1" >> "$state/missing"; }

step 1 "Checking disk, compiler and network"
mkdir -p "$HOME/.cache/locks" "$w/.tmp" "$state"
exec 9>"$HOME/.cache/locks/bootstrap.lock"
flock -w 1800 9 || { echo "ERROR: another setup is still running." >&2; exit 1; }
: > "$state/missing"
free_mb="$(df -Pm "$HOME" | awk 'NR==2 {print $4}')"
[ "$free_mb" -ge 8192 ] || { echo "ERROR: 8 GB of free space is needed under $HOME, and there are $free_mb MB." >&2; exit 1; }
[ -x /usr/bin/cc ] || { echo "ERROR: /usr/bin/cc is missing. Rust and Blood need it to link programs." >&2; exit 1; }
# The user was asked for all of them by websites.sh. This only looks whether they answer.
hosts="$(bash "$kit/scripts/websites.sh" --list)"
net="$(mktemp -d "$w/.tmp/net.XXXXXX")"
for h in $hosts; do (curl -sS -o /dev/null --max-time 20 "https://$h/" 2>/dev/null || touch "$net/$h") & done; wait
blocked="$(ls "$net")"; rm -rf "$net"
[ -z "$blocked" ] || note "These websites did not answer: $(echo $blocked). Run websites.sh, ask the user to allow them, then run this again."
if grep -qxE 'github.com|conda.anaconda.org' <<<"$blocked"; then echo "ERROR: github.com and conda.anaconda.org are needed for the setup." >&2; exit 2; fi

# ---------------------------------------------------------------- helpers
backup="$w/backups/ohmymuse-$(date +%Y%m%d-%H%M%S)"
retire() { # move something the user or Muse may have changed out of the way, and never delete it
  [ -e "$1" ] || [ -L "$1" ] || return 0
  mkdir -p "$backup/$(dirname "${1#"$HOME"/}")"; mv "$1" "$backup/${1#"$HOME"/}"
}
runs() { command -v "$1" >/dev/null 2>&1 && "$@" >/dev/null 2>&1; }
fetch() { curl --proto '=https' --tlsv1.2 -fsSL --retry 3 --max-time 600 "$1" -o "$2"; }
unpack() { # <archive> <program> <folder>: moved at the end, so a reset never leaves half a program behind
  local d; d="$(mktemp -d "$w/.tmp/unpack.XXXXXX")"
  tar -xzf "$1" -C "$d" "$2" 2>/dev/null || tar -xzf "$1" -C "$d"
  chmod +x "$d/$2"; mv -f "$d/$2" "$3/$2"; rm -rf "$d" "$1"
}
put_skill() { # <name> <folder>: install a skill, with this kit's skill.yaml next to it
  local dst="$w/custom-skills/$1" new; new="$(mktemp -d "$w/.tmp/skill.XXXXXX")"
  cp -RL "$2/." "$new/"; chmod -R u+w "$new"
  [ ! -f "$kit/custom-skills/$1/skill.yaml" ] || cp "$kit/custom-skills/$1/skill.yaml" "$new/"
  if diff -rq "$new" "$dst" >/dev/null 2>&1; then rm -rf "$new"; return 0; fi
  if [ "$repair" = 1 ] && [ -f "$dst/SKILL.md" ] && [ -z "${3:-}" ]; then rm -rf "$new"; return 0; fi   # Muse may have improved it
  retire "$dst"; mv "$new" "$dst"; note "skill: $1"
}

step 2 "Installing the kit's own scripts, library and project template"
mkdir -p "$w"/{bin,projects,custom-skills,pixi-global,node-tools,backups} "$HOME"/{.pixi/bin,.cargo/bin,.rustup,memory/topics} "$HOME/.local/share/fonts"
echo "$kit" > "$state/kit"   # ready.sh continues from here after a reset
for f in "$kit"/scripts/*; do
  [ -f "$f" ] || continue
  case "$(basename "$f")" in bootstrap.sh|update-library.sh) ;; *) install -m 0755 "$f" "$w/bin/$(basename "$f")" ;; esac
done
for d in library project-template; do rm -rf "${w:?}/$d.new"; cp -a "$kit/$d" "$w/$d.new"; rm -rf "${w:?}/$d"; mv "$w/$d.new" "$w/$d"; done
for f in bin/bd-safe.sh bin/new-rust-project.sh bin/new-fullstack-project.sh bin/worktree-audit.sh prompts; do retire "$w/$f"; done   # of older versions
mark="# >>> ohmymuse >>>"
if ! grep -Fq "$mark" "$HOME/.bashrc" 2>/dev/null; then
  touch "$HOME/.bashrc"; sed -i '/# >>> muse-rust-beast-kit rehydrate >>>/,/# <<< muse-rust-beast-kit rehydrate <<</d' "$HOME/.bashrc"
  printf '\n%s\n[ ! -f "$HOME/workspace/bin/rehydrate.sh" ] || source "$HOME/workspace/bin/rehydrate.sh"\n# <<< ohmymuse <<<\n' "$mark" >> "$HOME/.bashrc"
fi
# shellcheck source=/dev/null
source "$w/bin/rehydrate.sh"
# The user can do this while the rest installs. 9>&-: a login that waits for them must not keep the lock of this setup.
[ "$login" = 0 ] || { echo; "$w/bin/login.sh" 9>&- || true; echo; }

step 3 "Installing Pixi, and with it Rust, its tools, Clang, uv, ruff and what the browsers need"
if ! "$PIXI_HOME/bin/pixi" --version >/dev/null 2>&1 || [ "$update" = 1 ]; then
  t="$(mktemp "$TMPDIR/pixi.XXXXXX")"
  fetch "https://github.com/prefix-dev/pixi/releases/latest/download/pixi-x86_64-unknown-linux-musl.tar.gz" "$t"; unpack "$t" pixi "$PIXI_HOME/bin"
fi
px="$w/pixi-global"; envs="$px/.pixi/envs"
envs_wanted="default browser"; [ "$light" = 0 ] || envs_wanted="default"
tools_run() { # the tools start, and a small program compiles, links and runs
  local t d; for t in cargo rustc uv ruff clang cargo-nextest; do "$envs/default/bin/$t" --version >/dev/null 2>&1 || return 1; done
  d="$(mktemp -d "$TMPDIR/try.XXXXXX")"; echo 'fn main() { println!("ok"); }' > "$d/a.rs"; echo 'int main(void) { return 0; }' > "$d/b.c"
  "$envs/default/bin/rustc" -C linker=/usr/bin/cc -o "$d/a" "$d/a.rs" >/dev/null 2>&1 && [ "$("$d/a")" = ok ] && "$w/bin/clang" -o "$d/b" "$d/b.c" >/dev/null 2>&1 && "$d/b"
  local rc=$?; rm -rf "$d"; return $rc
}
install_envs() { local e; for e in $envs_wanted; do (cd "$px" && pixi install -q "$@" -e "$e") || return 1; done; }
if [ "$repair" = 1 ] && [ -f "$px/pixi.lock" ]; then   # Muse's own additions live in these files, so a repair keeps them
  tools_run || rm -rf "$envs/default"
  "$envs/browser/bin/fc-match" >/dev/null 2>&1 || rm -rf "$envs/browser"
  install_envs --locked
elif cmp -s "$kit/pixi-global/pixi.toml" "$state/pixi.toml" && [ "$update" = 0 ] && [ -f "$px/pixi.lock" ] && tools_run; then
  install_envs --locked
else
  old="$(mktemp -d "$TMPDIR/pixi-old.XXXXXX")"; cp "$px"/pixi.* "$old/" 2>/dev/null || true
  cp "$kit/pixi-global/pixi.toml" "$px/pixi.toml"
  if [ "$tested" = 0 ] && rm -f "$px/pixi.lock" && install_envs && tools_run; then note "newest versions"
  else
    # An update that does not work goes back to what was here. A first setup takes the tested versions.
    if [ "$update" = 1 ] && [ "$tested" = 0 ] && [ -f "$old/pixi.lock" ]; then note "The newest versions do not work together. Going back to the versions that were here."
    else old="$kit/pixi-global"; [ "$tested" = 1 ] || note "The newest versions do not work together. Installing the versions this kit was tested with."; fi
    cp "$old/pixi.toml" "$old/pixi.lock" "$px/"; rm -rf "$envs/default"; install_envs --locked
    tools_run || { echo "ERROR: the tools from Pixi do not run." >&2; exit 1; }
  fi
  cp "$kit/pixi-global/pixi.toml" "$state/pixi.toml"; rm -rf "$TMPDIR"/pixi-old.*
fi
# shellcheck source=/dev/null
source "$w/bin/rehydrate.sh"   # again, because it looks for the tools that are here now

step 4 "Installing ohmyrust"
get_ohmyrust() { # <version, or nothing for the newest>
  local t; t="$(mktemp "$TMPDIR/omr.XXXXXX")"
  fetch "https://github.com/agnogad/ohmyrust/releases/${1:+download/v}${1:-latest/download}/ohmyrust-x86_64-unknown-linux-gnu" "$t" &&
    chmod +x "$t" && "$t" --version >/dev/null 2>&1 && mv -f "$t" "$CARGO_HOME/bin/ohmyrust" || { rm -f "$t"; return 1; }
}
known="$(sed -n 's/^ohmyrust=//p' "$kit/project-template/tools/versions")"
if [ "$update" = 1 ] || ! runs "$CARGO_HOME/bin/ohmyrust" --version; then
  { [ "$tested" = 0 ] && get_ohmyrust ""; } || get_ohmyrust "$known" || runs "$CARGO_HOME/bin/ohmyrust" --version ||
    { echo "ERROR: ohmyrust could not be installed from github.com." >&2; exit 1; }
fi
t="$(mktemp -d "$TMPDIR/omr.XXXXXX")"   # the skill that belongs to exactly this ohmyrust
if HOME="$t" ohmyrust install >/dev/null 2>&1 && [ -f "$t/.agents/skills/ohmyrust/SKILL.md" ]; then
  cp "$kit/custom-skills/ohmyrust/LICENSE" "$t/.agents/skills/ohmyrust/"; put_skill ohmyrust "$t/.agents/skills/ohmyrust" from-tool
fi
rm -rf "$t"

step 5 "Installing Context7, Bloodwright, Playwright and their browsers"
nt="$w/node-tools"
npm_="$(command -v npm || true)"
node_runs() { runs ctx7 --version && runs bloodwright --version && runs playwright --version && runs playwright-cli --version && ls "$nt"/node_modules/@context-dot-dev/blood-browser-linux-*/bin/blood-browser >/dev/null 2>&1; }
browsers_run() {
  runs "$w/bin/blood-browser" --version && "$w/bin/chromium" --version >/dev/null 2>&1 &&
  [ "$("$w/bin/chromium" --headless --disable-gpu --dump-dom 'data:text/html,<p id=a></p><script>a.textContent=6*7</script>' 2>/dev/null | grep -o '>42<')" = '>42<' ]
}
if [ "$light" = 1 ]; then note "skipped"
elif [ -z "$npm_" ]; then later "Context7 and the browsers" "npm is missing on this computer."
elif [ "$update" = 1 ] || ! node_runs || ! browsers_run; then
  rm -rf "$nt/new"; mkdir -p "$nt/new"
  mapfile -t npm_newest < <(jq -r '.dependencies | keys[] | . + "@latest"' "$kit/node-tools/package.json")
  get() { # <npm words...>: a fresh install next to the old one, which replaces it only when it works
    rm -rf "$nt/new/node_modules"; cp "$kit/node-tools/package.json" "$nt/new/"
    (cd "$nt/new" && npm "$@" --no-audit --no-fund --loglevel=error >/dev/null) || return 1
    # Without Chromium a first setup still keeps Context7 and Bloodwright. An update goes back to what was here.
    PLAYWRIGHT_BROWSERS_PATH="$nt/browsers" "$nt/new/node_modules/.bin/playwright" install --only-shell chromium >"$state/chromium.log" 2>&1 ||
      [ ! -d "$nt/node_modules" ] || return 1
    rm -rf "$nt/old"; [ ! -d "$nt/node_modules" ] || { mkdir -p "$nt/old"; mv "$nt/node_modules" "$nt"/package*.json "$nt/old/" 2>/dev/null || true; }
    mv "$nt"/new/node_modules "$nt"/new/package*.json "$nt/"
    ln -sfn "$(ls "$nt"/node_modules/@context-dot-dev/blood-browser-linux-*/bin/blood-browser | head -1)" "$w/bin/blood-browser"
    export PATH="$PATH:$nt/node_modules/.bin"; hash -r
    # Fonts for every language the user may write in. Blood Browser reads real files only, so copy them.
    cp -n "$envs"/browser/fonts/Noto*.ttf "$HOME/.local/share/fonts/" 2>/dev/null || true
    node_runs && browsers_run
  }
  back() { [ ! -d "$nt/old" ] || { rm -rf "$nt/node_modules" "$nt"/package*.json; mv "$nt"/old/* "$nt/"; }; }
  if [ "$tested" = 0 ] && get install "${npm_newest[@]}"; then note "newest versions"
  elif cp "$kit/node-tools/package-lock.json" "$nt/new/" && get ci; then note "the versions this kit was tested with"
  else back; later "Context7 or a browser" "Run websites.sh, because the user may not have allowed them all, and then this again. The reason: $state/chromium.log"; fi
  rm -rf "$nt/new" "$nt/old"
fi
"$w/bin/add-tool.sh" --again || later "a tool added earlier" "See: add-tool.sh list"

step 6 "Installing Blood"
blood_runs() { # a small program compiles, links and runs
  local d rc=0; runs "$HOME/.blood/bin/blood" --version || return 1
  d="$(mktemp -d "$TMPDIR/blood.XXXXXX")"; (cd "$d" && "$HOME/.blood/bin/blood" new hello && cd hello && "$HOME/.blood/bin/blood" build) >/dev/null 2>&1 || rc=1
  rm -rf "$d"; return $rc
}
if [ "$light" = 1 ]; then note "skipped"
elif [ "$update" = 1 ] || ! blood_runs; then
  known="$(sed -n 's/^blood=//p' "$kit/project-template/tools/versions")"; newest=""
  [ "$tested" = 1 ] || newest="$(curl -fsSL --max-time 30 https://github.com/anomalyco/blood/releases/latest/download/SHA256SUMS.txt 2>/dev/null | sed -n 's/.*blood-\([0-9.]*\)-linux-x86_64\.tar\.gz$/\1/p' | sed -n 1p || true)"
  t="$(mktemp "$TMPDIR/blood.XXXXXX")"; done_=""
  if fetch https://blood-lang.org/install.sh "$t"; then
    for v in $newest $known; do
      sh "$t" --version "$v" >"$state/blood.log" 2>&1 && blood_runs && { done_="$v"; break; }
      note "Blood $v does not work here"
    done
  fi
  rm -f "$t"; [ -z "$done_" ] && later "Blood" "See: $state/blood.log" || note "Blood $done_"
fi
[ ! -f "$HOME/.blood/default/share/skill/SKILL.md" ] || put_skill blood "$HOME/.blood/default/share/skill" from-tool   # the skill of exactly this Blood

step 7 "Installing the skills"
for name in subagent-driven-development requesting-code-review using-git-worktrees verification-before-completion show-me-your-work unslop \
  arena swarm interrogate blast-radius create-verification-skill hillclimb test-driven-development systematic-debugging; do
  retire "$w/custom-skills/$name"   # of older versions. The originals are in ~/workspace/library now.
done
for d in "$kit"/custom-skills/*/; do
  name="$(basename "$d")"
  case "$name" in ohmyrust) [ ! -f "$w/custom-skills/ohmyrust/SKILL.md" ] || continue ;; esac
  [ ! -f "$d/SKILL.md" ] || put_skill "$name" "$d"
done

step 8 "Installing the files Muse reads in every chat"
if [ "$native" = 0 ]; then note "skipped"
else
  mkdir -p "$state/native"   # what this kit put there, to tell a change of the user from an older version of the kit
  for f in IDENTITY.md SOUL.md; do
    if ! cmp -s "$kit/native-files/$f" "$HOME/$f"; then
      if [ -s "$HOME/$f" ] && { [ "$repair" = 1 ] || { [ -f "$state/native/$f" ] && ! cmp -s "$state/native/$f" "$HOME/$f"; }; }; then note "$f: kept yours"; continue; fi
      retire "$HOME/$f"; cp "$kit/native-files/$f" "$HOME/$f"
    fi
    cp "$kit/native-files/$f" "$state/native/$f"
  done
  # These two may hold the user's own notes. Replace our block and keep every other line.
  for f in AGENTS.md TOOLS.md; do
    new="$(cat "$kit/native-files/$f")"; old="$(cat "$HOME/$f" 2>/dev/null || true)"
    if [ "$repair" = 1 ] && grep -q "ohmymuse start" <<<"$old"; then continue; fi
    case "$old" in "# Agents & Execution Rules (v4"*|"# Tools & Persistent Environment (v4"*) old="" ;; esac
    rest="$(sed '/<!-- ohmymuse start -->/,/<!-- ohmymuse end -->/d' <<<"$old")"
    [ -z "${rest//[[:space:]]/}" ] || new="$new"$'\n\n'"$(sed '/./,$!d' <<<"$rest")"
    [ "$new" != "$(cat "$HOME/$f" 2>/dev/null || true)" ] || continue
    retire "$HOME/$f"; printf '%s\n' "$new" > "$HOME/$f"
  done
  # These two hold what Muse has learned. Add our lines once and keep everything that is there.
  for f in USER.md MEMORY.md; do
    if [ ! -e "$HOME/$f" ]; then cp "$kit/native-files/$f" "$HOME/$f"
    elif ! grep -q "ohmymuse" "$HOME/$f"; then
      mkdir -p "$backup"; cp -a "$HOME/$f" "$backup/$f"
      { echo; sed -n '/^## /,$p' "$kit/native-files/$f"; } >> "$HOME/$f"; note "$f: kept yours, added the kit's lines at the end"
    fi
  done
fi

touch "$state/done"; date +%F > "$state/tried"
[ "$login" = 0 ] || { echo "==> For the user: show these links now, unless they are connected"; "$w/bin/login.sh" 9>&- || true; }   # Context7 is here only since step 5
echo "==> Checking the result"
"$w/bin/verify.sh"
