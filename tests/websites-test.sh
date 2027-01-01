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
n=$(($(bash "$kit/scripts/websites.sh" --list | wc -w) + 2))
ok "every website is asked once" '[ "$(wc -l < "$box/asked")" = "$n" ] && [ "$(sort -u "$box/asked" | wc -l)" = "$n" ]'
echo nothing > "$box/shut"; : > "$box/asked"
ok "the next run remembers the project's websites" '[ "$(bash "$kit/scripts/websites.sh")" = "ALL OPEN" ] && grep -q pay.example.com "$box/asked"'
ok "commas, a * and a port do no harm" 'bash "$kit/scripts/websites.sh" "one.example.net, *.two.example.net" three.example.net:443,https://four.example.net/v1 >/dev/null 2>&1 &&
  [ "$(grep -c "https://\(one\|two\|three\|four\).example.net/$" "$box/asked")" = 4 ]'
: > "$box/asked"
ok "the first run of the hourly job asks, and the next ones do not" '[ "$(bash "$kit/scripts/websites.sh" --once)" = "ALL OPEN" ] && [ -s "$box/asked" ] && : > "$box/asked" &&
  [ "$(bash "$kit/scripts/websites.sh" --once)" = "ASKED BEFORE" ] && [ ! -s "$box/asked" ]'
ok "a new website is asked there once more" 'bash "$kit/scripts/websites.sh" new.example.net >/dev/null; : > "$box/asked"; bash "$kit/scripts/websites.sh" --once >/dev/null; grep -q new.example.net "$box/asked"'
# Playwright's own website sends each download on to these two. A card for them came in the middle of the setup.
ok "the places behind cdn.playwright.dev are asked too" 'grep -q "storage.googleapis.com" "$box/asked" && grep -q "playwright.download.prss.microsoft.com" "$box/asked"'
ok "a wrong name is refused" '! bash "$kit/scripts/websites.sh" "not a site" 2>/dev/null'
exit $fails
