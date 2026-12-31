#!/usr/bin/env bash
# Proves that the environment survives a Muse reset. Needs docker.
# Every step runs in a new container, so everything outside the home folder is wiped between steps.
# Extra docker options for a restricted network: RESET_DOCKER_ARGS="..."
set -uo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
box="$(mktemp -d)"; home="$box/hatch"; img=ohmymuse-reset-test
clean() { docker run --rm -v "$box:/box" "$img" rm -rf /box/hatch >/dev/null 2>&1; rm -rf "$box"; }
trap clean EXIT
read -ra extra <<<"${RESET_DOCKER_ARGS:-}"
fails=0; check() { if [ "$2" = 0 ]; then echo "ok    $1"; else echo "FAIL  $1"; tail -15 "$box/out"; fails=1; fi; }
# muse <network> <command>: a freshly reset Muse with the same home folder
muse() { docker run --rm --network "$1" --memory 6g --cpus "${RESET_CPUS:-1.5}" "${extra[@]}" -v "$home:/home/hatch" -e HOME=/home/hatch -w /home/hatch "$img" bash -c "$2" > "$box/out" 2>&1; }

# What Muse has from the start: gcc, git, gh, jq, python3, Node 24, bun. No Rust, no uv, no browser.
docker image inspect "$img" >/dev/null 2>&1 || docker build -q -t "$img" - >/dev/null <<'D' || exit 1
FROM ubuntu:24.04
RUN apt-get update -qq && apt-get install -qqy --no-install-recommends gcc libc6-dev git gh curl jq ca-certificates python3 unzip xz-utils pkg-config >/dev/null
RUN curl -fsSL https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt | grep -o 'node-v24[^ ]*-linux-x64.tar.xz' | head -1 > /tmp/n && curl -fsSL "https://nodejs.org/dist/latest-v24.x/$(cat /tmp/n)" | tar -xJ -C /usr/local --strip-components=1 && node --version
RUN curl -fsSL https://github.com/oven-sh/bun/releases/latest/download/bun-linux-x64-baseline.zip -o /tmp/b.zip && unzip -qj /tmp/b.zip -d /usr/local/bin && rm /tmp/b.zip && bun --version
D
mkdir -p "$home/workspace/ohmymuse"; (cd "$kit" && git ls-files -co --exclude-standard -z | xargs -0 tar -cf - --ignore-failed-read 2>/dev/null) | tar -xf - -C "$home/workspace/ohmymuse"
printf '# MEMORY.md\n- The shop opens at nine.\n' > "$home/MEMORY.md"
ready='workspace/bin/ready.sh'

# Switch the machine off twice while it installs. Waiting for the step works on fast and slow machines.
cut_at() { muse host "workspace/ohmymuse/scripts/bootstrap.sh --no-login > setup.log 2>&1 &
  for _ in \$(seq 1800); do grep -qF '[$1/8]' setup.log 2>/dev/null && break; sleep 0.1; done; sleep $2"; }
cut_at 3 4; cut_at 5 1
cut=1; [ -e "$home/workspace/.ohmymuse/done" ] || cut=0; check "setup is cut off twice in the middle" "$cut"
muse host "$ready"; rc=$?; [ $rc = 0 ] && [ "$(tail -1 "$box/out")" = READY ]; check "after the reset, ready.sh finishes the setup" $?
grep -q "opens at nine" "$home/MEMORY.md" && grep -q "ready.sh" "$home/AGENTS.md"; check "memory kept, rules installed" $?

# No network from here on: nothing may be downloaded again.
muse none "$ready"; grep -qx READY "$box/out" && ! grep -q Repairing "$box/out"; check "after another reset, everything is still there" $?
muse none 'source workspace/bin/rehydrate.sh && cd workspace && cargo new -q t && cd t && cargo test --offline'; check "Rust still builds and tests" $?
muse none 'source workspace/bin/rehydrate.sh && cd workspace && blood new b && cd b && blood build && blood test'; check "Blood too" $?
muse none 'source workspace/bin/rehydrate.sh && uv --version && ruff --version && cargo nextest --version && ohmyrust --version && ctx7 --version && playwright --version'; check "the other tools still run" $?
muse none 'source workspace/bin/rehydrate.sh && echo "<h1>Hi</h1>" > page.html && (python3 -m http.server 8123 --bind 127.0.0.1 >/dev/null 2>&1 &) && sleep 1 &&
  bloodwright open http://127.0.0.1:8123/page.html >/dev/null && bloodwright snapshot | grep Hi && bloodwright close'; check "Bloodwright opens a page of this computer" $?

muse none 'echo "- mine" >> AGENTS.md; echo "- mine" >> SOUL.md'
muse host "rm workspace/pixi-global/.pixi/envs/default/bin/uv; rm -r workspace/custom-skills/python-pro workspace/custom-skills/beast-build; $ready"
check "a deleted tool and skill come back" $?
muse none 'source workspace/bin/rehydrate.sh && uv --version && [ -f workspace/custom-skills/beast-build/SKILL.md ] && grep -q "^- mine" AGENTS.md && grep -q "^- mine" SOUL.md'; check "the repair keeps changed files" $?
exit $fails
