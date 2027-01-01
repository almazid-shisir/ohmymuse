#!/usr/bin/env bash
# Checks the knock at all websites with a stand-in for curl.
# shellcheck disable=SC2034  # variables are read by eval
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; box="$(mktemp -d)"; trap 'rm -rf "$box"' EXIT
export HOME="$box" PATH="$box/bin:$PATH"; mkdir "$box/bin"
printf '#!/bin/sh\nfor u; do :; done\necho "$u" >> "$HOME/asked"\ncase "$u" in *"$(cat "$HOME/shut")"*) exit 56 ;; esac\n' > "$box/bin/curl"; chmod +x "$box/bin/curl"
fails=0; ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=1; fi; }
echo example.org > "$box/shut"
out="$(bash "$kit/scripts/websites.sh" https://api.example.org/v1 pay.example.com)"; code=$?
ok "a closed website is named" '[ "$code" = 1 ] && grep -qx "NOT OPEN: api.example.org" <<<"$out"'
ok "every website is asked once" '[ "$(wc -l < "$box/asked")" = 16 ] && [ "$(sort -u "$box/asked" | wc -l)" = 16 ]'
echo nothing > "$box/shut"; : > "$box/asked"
ok "the next run remembers the project's websites" '[ "$(bash "$kit/scripts/websites.sh")" = "ALL OPEN" ] && grep -q pay.example.com "$box/asked"'
ok "a wrong name is refused" '! bash "$kit/scripts/websites.sh" "not a site" 2>/dev/null'
exit $fails
