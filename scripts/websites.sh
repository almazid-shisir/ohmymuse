#!/usr/bin/env bash
# Knocks once at every website a build needs, all at the same time, so that Muse asks the user for all of them now.
#   websites.sh [website...]   the websites of the kit, and those of the project. It remembers the project's own.
#   websites.sh --once         for an hourly job: the same, but only in its first run and when a website is new
#   websites.sh --list         only print the websites of the kit
# Muse holds a request while its card waits for the user, so this waits up to five minutes for the answers.
set -uo pipefail
# cdn.playwright.dev sends every download on to one of the two names after it.
hosts="github.com api.github.com release-assets.githubusercontent.com raw.githubusercontent.com conda.anaconda.org
  registry.npmjs.org cdn.playwright.dev storage.googleapis.com playwright.download.prss.microsoft.com
  index.crates.io static.crates.io pypi.org files.pythonhosted.org blood-lang.org context7.com www.skills.sh"
case "${1:-}" in --list) echo "$hosts"; exit 0 ;; -h|--help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 0 ;; esac
own="${HOME:=/home/hatch}/workspace/.ohmymuse/websites"; mkdir -p "$(dirname "$own")"; touch "$own"
if [ "${1:-}" = --once ]; then   # a job can have permissions of its own, and at night nobody is there to answer
  shift; asked="${own%/*}/asked-hourly"; all="$(echo $hosts $(cat "$own"))"
  [ "$(cat "$asked" 2>/dev/null)" != "$all" ] || { echo "ASKED BEFORE"; exit 0; }
  echo "$all" > "$asked"
fi
set -f   # *.example.com is a name here, not a pattern for files
names="${*//,/ }"
for h in $names; do
  h="${h#*://}"; h="${h%%[/:]*}"; h="${h#\*.}"
  [[ "$h" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]] || { echo "websites.sh: $h is not the name of a website" >&2; exit 2; }
  grep -qxF "$h" "$own" || echo "$h" >> "$own"
done
closed="$(mktemp -d)"; trap 'rm -rf "$closed"' EXIT
# Muse can let a plain read pass without a card and ask later, in the middle of the build. So this sends two empty brackets.
for h in $hosts $(cat "$own"); do
  (curl -sS -o /dev/null --connect-timeout "${WAIT:-300}" --max-time "${WAIT:-300}" -d '{}' "https://$h/" 2>/dev/null || touch "$closed/$h") &
done; wait
left="$(ls "$closed")"
[ -n "$left" ] || { echo "ALL OPEN"; exit 0; }
echo "NOT OPEN: $(echo $left)"
echo "Ask the user to choose the lasting Allow for these, then run this again. Do not look for a way around it."
echo "One that stays closed after their Allow may have a wrong name: tell the user, and go on with the next step."
exit 1
