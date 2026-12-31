#!/usr/bin/env bash
# Installs on GitHub what this project needs, in the versions it was made with. gate.yml runs it before the gate.
# On Muse the kit has installed these tools already.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bin="$HOME/.local/bin"; mkdir -p "$bin"; export PATH="$bin:$HOME/.blood/bin:$PATH"
[ -z "${GITHUB_PATH:-}" ] || printf '%s\n' "$bin" "$HOME/.blood/bin" >> "$GITHUB_PATH"
has() { [ -n "$(git ls-files "$1" "*/$1")" ]; }
version() { sed -n "s/^$1=//p" tools/versions 2>/dev/null; }
get() { curl -fsSL --retry 3 --proto '=https' "$1" -o "$2"; }

if has pyproject.toml; then command -v uv >/dev/null || pipx install uv; fi
if has package.json; then command -v bun >/dev/null || npm install --global bun; fi
if has Cargo.toml; then
  for f in $(git ls-files rust-toolchain.toml '*/rust-toolchain.toml'); do (cd "$(dirname "$f")" && rustup toolchain install); done
  v="$(version ohmyrust)"; v="${v:+download/v$v}"
  get "https://github.com/agnogad/ohmyrust/releases/${v:-latest/download}/ohmyrust-x86_64-unknown-linux-gnu" "$bin/ohmyrust"
  chmod +x "$bin/ohmyrust"
fi
if has workspace.blood || has package.blood; then
  command -v clang >/dev/null || { sudo apt-get update -qq && sudo apt-get install -yqq clang lld; }
  pins="$(git grep -hoE '^\s*toolchain:\s*"[^"]+"' -- '*workspace.blood' '*package.blood' | grep -oE '[0-9][0-9.]*' | sort -u)"
  installer="$(mktemp)"; get https://blood-lang.org/install.sh "$installer"
  for v in ${pins:-""}; do sh "$installer" ${v:+--version "$v"}; done
  [ -n "$pins" ] || sh "$installer"
fi

# Programs that the spec needs on the computer itself: the rows "computer" of its table Dependencies.
wanted="$(awk -F'|' 'tolower($3) ~ /^[ `]*computer[ `]*$/ {print $4}' SPEC.md | grep -oE 'add-tool\.sh [^`|;&]+' | cut -d' ' -f2- | tr ' ' '\n' | sort -u || true)"
conda=()
for t in $wanted; do
  case "$t" in
    npm:*)   npm install --global "${t#npm:}" ;;
    uv:*)    command -v uv >/dev/null || pipx install uv; uv tool install "${t#uv:}" ;;
    cargo:*) cargo install --locked "${t#cargo:}" ;;
    *)       conda+=("${t#pixi:}") ;;
  esac
done
if [ "${#conda[@]}" -gt 0 ]; then   # from conda-forge, like on Muse
  get https://github.com/prefix-dev/pixi/releases/latest/download/pixi-x86_64-unknown-linux-musl.tar.gz "$HOME/pixi.tar.gz"
  tar -xzf "$HOME/pixi.tar.gz" -C "$bin" pixi
  env="$HOME/spec-tools"; mkdir -p "$env"; cd "$env"
  "$bin/pixi" init -q . && "$bin/pixi" add -q "${conda[@]}" && "$bin/pixi" install -q
  [ -z "${GITHUB_PATH:-}" ] || echo "$env/.pixi/envs/default/bin" >> "$GITHUB_PATH"
fi
