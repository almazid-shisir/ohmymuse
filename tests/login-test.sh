#!/usr/bin/env bash
# The login by link and code. Stand-ins for gh and ctx7 wait for a "user", so this proves our side only.
# shellcheck disable=SC2034  # the checks are read by eval
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; trap 'touch "$box/connected" "$box/c7"; sleep 0.3; rm -rf "$box"' EXIT
export HOME="$box/home" BOX="$box" PATH="$box/tools:$PATH"; mkdir -p "$HOME" "$box/tools"
cat > "$box/tools/gh" <<'S'
#!/usr/bin/env bash
echo "$*" >> "$BOX/gh.log"
case "$*" in
  "api user --jq .login") [ -e "$BOX/connected" ] && echo ada ;;
  "api user --include") [ -e "$BOX/connected" ] || exit 1; printf 'HTTP/2.0 200 OK\r\nX-Oauth-Scopes: %s\r\n\r\n{"login":"ada","id":42}\n' "$(cat "$BOX/scopes")" ;;
  "api user --jq .id") echo 42 ;;
  "auth login --help") echo "  --web" ;;
  "auth login"*) [ -z "${GH_TOKEN:-}" ] || { echo "GH_TOKEN is set"; exit 1; }
    echo "! First copy your one-time code: AB12-CD34"; echo "Open this URL to continue in your web browser: https://github.com/login/device"
    for _ in $(seq 200); do [ -e "$BOX/connected" ] && exit 0; sleep 0.1; done; exit 1 ;;
esac
S
cat > "$box/tools/ctx7" <<'S'
#!/usr/bin/env bash
case "$*" in
  whoami) [ -e "$BOX/c7" ] && echo "Logged in as ada" || { echo "Not logged in"; exit 1; } ;;
  "login --no-browser") echo "Open https://context7.com/device?user_code=XY99-ZZ11"; for _ in $(seq 200); do [ -e "$BOX/c7" ] && exit 0; sleep 0.1; done ;;
esac
S
echo "gist, read:org, repo, workflow" > "$box/scopes"; chmod +x "$box"/tools/*; login() { bash "$kit/scripts/login.sh" "$@" 2>&1; }
fails=0; ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1: ${out:-}"; fails=$((fails+1)); fi; }

out="$(login status)"; rc=$?
ok "it says what is missing"            '[ $rc = 1 ] && [[ "$out" == *"GitHub: not connected"* ]]'
export GH_TOKEN=x; s=$SECONDS; out="$(login)"
ok "link and code are there at once"    '[[ "$out" == *"https://github.com/login/device and enter the code AB12-CD34"* ]] && [ $((SECONDS - s)) -lt 5 ]'
ok "Context7 too"                       '[[ "$out" == *"https://context7.com/device?user_code=XY99-ZZ11"* ]]'
one="$(cat "$HOME/workspace/.ohmymuse/login/github.pid")"; out="$(login)"
ok "asked again, it shows the same code" '[[ "$out" == *AB12-CD34* ]] && [ "$one" = "$(cat "$HOME/workspace/.ohmymuse/login/github.pid")" ]'
ok "GitHub may change workflows"        'grep -q "auth login.*--scopes workflow" "$box/gh.log"'
out="$(login status)"; ok "status says it waits" '[[ "$out" == *"GitHub: waiting for the user"* ]]'
(sleep 1; touch "$box/connected") & out="$(LOGIN_WAIT=5 login wait)"; rc=$?
ok "wait ends when the user is done"    '[ $rc = 0 ] && [[ "$out" == "GitHub: connected as ada" ]]'
ok "commits carry the user's name"      '[ "$(git config --global user.name)" = ada ] && [ "$(git config --global user.email)" = "42+ada@users.noreply.github.com" ]'
ok "git uses the login"                 'grep -q "auth setup-git" "$box/gh.log"'
touch "$box/c7"; out="$(login)"
ok "afterwards nothing is asked"        '[[ "$out" == *"GitHub: connected as ada"* && "$out" == *"Context7: connected"* ]]'
rm "$box/connected" "$HOME/.gitconfig"; : > "$box/gh.log"; login >/dev/null; touch "$box/connected"   # the user finishes while nobody looks
for _ in $(seq 50); do [ ! -s "$HOME/.gitconfig" ] || break; sleep 0.1; done; out="$(cat "$box/gh.log")"
ok "git can push as soon as the user is done" '[ "$(git config --global user.name)" = ada ] && grep -q "auth setup-git" "$box/gh.log"'
sleep 0.5; echo "gist, read:org, repo" > "$box/scopes"; out="$(login status; login)"
ok "a login without the right to push workflows is renewed" '[[ "$out" == *"GitHub: not connected"*"enter the code AB12-CD34"* ]]'
echo; [ "$fails" = 0 ] && echo "The login works." || { echo "$fails failed"; exit 1; }
