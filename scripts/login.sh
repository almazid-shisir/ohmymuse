#!/usr/bin/env bash
# Connects GitHub and Context7 with a link and a code. The user opens the link on any device.
#   login.sh           start what is missing, print the links and codes, and return at once
#   login.sh status    one line for each: connected, waiting for the user, or not connected
#   login.sh wait      wait up to 15 minutes for GitHub, then finish the setup of git
# GitHub is needed: projects are created and saved there. Context7 is optional and free. It gives more
# lookups of library documentation.
set -uo pipefail
export HOME="${HOME:-/home/hatch}"
[ ! -f "$HOME/workspace/bin/rehydrate.sh" ] || source "$HOME/workspace/bin/rehydrate.sh"
state="$HOME/workspace/.ohmymuse/login"; mkdir -p "$state"

github() { # the user's name, when this login may also push workflows. Without that right GitHub refuses the first push of a project.
  local answer scopes; answer="$(gh api user --include 2>/dev/null)" || return 1
  scopes="$(tr -d '\r' <<<"$answer" | sed -n 's/^x-oauth-scopes: *//Ip')"   # empty for the kinds of login that have no scopes
  [ -z "$scopes" ] || [[ ", $scopes," == *", workflow,"* ]] || return 1
  sed -n '/^{/,$p' <<<"$answer" | jq -r .login
}
context7() { command -v ctx7 >/dev/null 2>&1 && [[ "$(ctx7 whoami 2>/dev/null)" == *"Logged in"* ]]; }
waiting() { [ -s "$state/$1.pid" ] && tr '\0' ' ' 2>/dev/null < "/proc/$(cat "$state/$1.pid")/cmdline" | grep login >/dev/null; }

finish() { # after GitHub is connected: git uses the login, and commits carry the user's GitHub name
  local me id; me="$(github)" || return 1; [ -n "$me" ] || return 1
  exec 6>"$state/finish.lock"; flock 6   # the login in the background does this too, maybe at the same moment
  gh auth setup-git --hostname github.com >/dev/null 2>&1
  id="$(gh api user --jq .id 2>/dev/null)"
  git config --global user.name >/dev/null || git config --global user.name "$me"
  git config --global user.email >/dev/null || git config --global user.email "$id+$me@users.noreply.github.com"
  echo "$me" > "$state/github.user"; exec 6>&-
}

start() { # <name> <words that show the link has been printed> <command...>
  local name="$1" sign="$2"; shift 2
  if ! waiting "$name"; then
    : > "$state/$name.log"
    setsid "$@" >"$state/$name.log" 2>&1 </dev/null & echo $! > "$state/$name.pid"
  fi
  for _ in $(seq 100); do grep -q "$sign" "$state/$name.log" && return 0; sleep 0.2; done
  return 1
}

case "${1:-start}" in
  start)
    if finish; then echo "GitHub: connected as $(cat "$state/github.user")"
    else
      unset GH_TOKEN GITHUB_TOKEN   # with one of these set, gh refuses to log in
      extra=(); [[ "$(gh auth login --help 2>/dev/null)" != *--no-expiring* ]] || extra=(--no-expiring)
      # When the user is done, it sets up git by itself, so that a push can come at any moment.
      if start github "login/device" bash -c 'gh auth login "$@" && exec bash "$0" status' "$0" --web --hostname github.com --git-protocol https --scopes workflow "${extra[@]}"; then
        echo "GitHub: open https://github.com/login/device and enter the code $(grep -oE '[A-Z0-9]{4}-[A-Z0-9]{4}' "$state/github.log" | head -1)"
      else echo "GitHub: the login did not start:"; tail -5 "$state/github.log"; fi
    fi
    if ! command -v ctx7 >/dev/null 2>&1; then :
    elif context7; then echo "Context7: connected"
    elif start context7 "user_code=" ctx7 login --no-browser; then
      echo "Context7 (optional, free): open $(grep -oE 'https://[^ ]*user_code=[A-Z0-9-]+' "$state/context7.log" | head -1)"
    fi
    ;;
  status)
    if finish; then echo "GitHub: connected as $(cat "$state/github.user")"
    elif waiting github; then echo "GitHub: waiting for the user"; else echo "GitHub: not connected. Run login.sh"; fi
    if context7; then echo "Context7: connected"; elif waiting context7; then echo "Context7: waiting for the user"; else echo "Context7: not connected (optional)"; fi
    [ -n "$(github)" ] ;;
  wait)
    for _ in $(seq "${LOGIN_WAIT:-300}"); do
      if finish; then echo "GitHub: connected as $(cat "$state/github.user")"; exit 0; fi
      waiting github || break
      sleep 3
    done
    echo "GitHub: not connected. Run login.sh for a new code, and show it to the user."; exit 1 ;;
  *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
