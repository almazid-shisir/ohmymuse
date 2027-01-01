#!/usr/bin/env bash
# Installs a program or a library for this computer, in the home folder, and remembers it.
# A library that a project uses goes into the project instead: cargo add, bun add, uv add, blood pkg add.
#   add-tool.sh <name>...                   from conda-forge through Pixi: postgresql, ffmpeg, libpq, redis-server
#   add-tool.sh npm:<name> cargo:<name> uv:<name>    from another place
#   add-tool.sh list                        what was added, and when
#   add-tool.sh --again                     install everything on that list again
set -uo pipefail
export HOME="${HOME:-/home/hatch}"
source "$HOME/workspace/bin/rehydrate.sh"
list="$HOME/workspace/.ohmymuse/tools.tsv"; mkdir -p "$(dirname "$list")"; touch "$list"
[ "$#" -gt 0 ] || { sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 2; }
case "$1" in
  -h|--help) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 0 ;;
  list) column -t -s "$(printf '\t')" "$list" 2>/dev/null || cat "$list"; exit 0 ;;
  --again) mapfile -t want < <(cut -f1 "$list"); again=1 ;;
  *) want=("$@"); again=0 ;;
esac
exec 8>"$HOME/.cache/locks/tools.lock"; flock -w 1800 8 || { echo "add-tool.sh: another install is still running" >&2; exit 1; }
bad=0
for t in "${want[@]}"; do
  [[ "$t" == *:* ]] || t="pixi:$t"
  from="${t%%:*}"; name="${t#*:}"
  case "$from" in
    pixi)
      dir="$HOME/workspace/pixi-global"
      if [ "$again" = 1 ] && grep -qE "^\"?${name%%[<>=]*}\"? *=" "$dir/pixi.toml"; then continue; fi
      (cd "$dir" && pixi add -q "$name" && pixi install -q -e default) ;;
    npm)
      rest="${name:1}"; dir="$HOME/workspace/node-tools"   # the name without its version: @scope/tool@1.2 -> @scope/tool
      if [ "$again" = 1 ] && [ -d "$dir/node_modules/${name:0:1}${rest%%@*}" ]; then continue; fi
      (cd "$dir" && npm install --no-audit --no-fund --loglevel=error "$name" >/dev/null) ;;
    cargo) cargo binstall --no-confirm --disable-telemetry --log-level error "$name" || env RUSTC_WRAPPER="" cargo install --locked -j 2 "$name" ;;
    uv)    uv tool install -q "$name" ;;
    *) echo "add-tool.sh: unknown source $from. Use pixi, npm, cargo or uv." >&2; bad=1; continue ;;
  esac
  if [ $? = 0 ]; then
    grep -qF "$from:$name	" "$list" || printf '%s\t%s\n' "$from:$name" "$(date +%F)" >> "$list"
    [ "$again" = 1 ] || echo "Installed $name from $from"
  else echo "add-tool.sh: $name from $from failed" >&2; bad=1; fi
done
exit $bad
