#!/usr/bin/env bash
# A screen that exists only in memory, to see and use a desktop app. Web pages do not need it.
#   screen.sh start [1280x800]      switch it on. The first time it installs itself.
#   screen.sh run <command...>      open an app on it. The app's output goes to the screen's log.
#   screen.sh shot <file.png>       save a picture of the screen
#   screen.sh do <xdotool words>    use it: do mousemove 640 400 click 1 | do type hello | do key Return
#   screen.sh stop                  close the apps and switch it off
set -euo pipefail
export HOME="${HOME:-/home/hatch}"
[ ! -f "$HOME/workspace/bin/rehydrate.sh" ] || source "$HOME/workspace/bin/rehydrate.sh"
env="$HOME/workspace/pixi-global/.pixi/envs/desktop"
state="$HOME/workspace/.ohmymuse/screen${SCREEN_NAME:+-$SCREEN_NAME}"   # SCREEN_NAME gives an agent its own screen
usage() { sed -n '2,7s/^# \{0,1\}//p' "$0"; exit "${1:-2}"; }
say() { echo "screen.sh: $*" >&2; }
alive() { [ -s "$state/pid" ] && kill -0 "$(cat "$state/pid")" 2>/dev/null; }
need() { alive || { say "the screen is off. Run: screen.sh start"; exit 1; }; }
on_screen() { # run something with the screen's own libraries
  XDG_RUNTIME_DIR="$state/run" DISPLAY="$(cat "$state/display")" LD_LIBRARY_PATH="$env/lib" \
  LIBGL_ALWAYS_SOFTWARE=1 LIBGL_DRIVERS_PATH="$env/lib/dri" __EGL_VENDOR_LIBRARY_DIRS="$env/share/glvnd/egl_vendor.d" \
  VK_DRIVER_FILES="$(echo "$env"/share/vulkan/icd.d/lvp_icd*.json)" XKB_CONFIG_ROOT="$env/share/X11/xkb" "$@"
}

case "${1:-}" in
  start)
    alive && { echo "The screen is already on: $(cat "$state/display")"; exit 0; }
    size="${2:-1280x800}"
    if [ ! -x "$env/bin/weston" ]; then
      echo "Installing the screen once. This takes about a minute."
      (cd "$HOME/workspace/pixi-global" && pixi install --locked -q -e desktop)
    fi
    rm -rf "$state"; mkdir -p "$state/run" /tmp/.X11-unix; chmod 700 "$state/run"; chmod 1777 /tmp/.X11-unix
    XDG_RUNTIME_DIR="$state/run" XKB_CONFIG_ROOT="$env/share/X11/xkb" PATH="$env/bin:$PATH" setsid "$env/bin/weston" \
      --backend=headless --fake-seat --renderer=pixman --shell=kiosk --xwayland --width="${size%x*}" --height="${size#*x}" \
      --socket=screen --debug --idle-time=0 --log="$state/weston.log" >"$state/log" 2>&1 </dev/null &
    echo $! > "$state/pid"
    for _ in $(seq 100); do
      display="$(grep -oE 'listening on display :[0-9]+' "$state/weston.log" 2>/dev/null | grep -oE ':[0-9]+' || true)"
      [ -z "$display" ] || break; sleep 0.1
    done
    [ -n "$display" ] || { say "the screen did not start"; tail -5 "$state/log" "$state/weston.log" >&2; exit 1; }
    echo "$display" > "$state/display"; echo "The screen is on: $display, $size" ;;
  run)
    need; shift; [ "$#" -gt 0 ] || usage
    on_screen setsid "$@" >>"$state/log" 2>&1 </dev/null &
    app=$!; echo "$app" >> "$state/apps"; sleep "${SCREEN_WAIT:-3}"
    kill -0 "$app" 2>/dev/null || { say "the app has ended:"; tail -20 "$state/log" >&2; exit 1; }
    echo "The app is open (process $app)" ;;
  shot)
    need; [ "$#" = 2 ] || usage
    out="$(realpath -m "$2")"; mkdir -p "$(dirname "$out")"; tmp="$(mktemp -d "$state/shot.XXXX")"
    (cd "$tmp" && XDG_RUNTIME_DIR="$state/run" WAYLAND_DISPLAY=screen "$env/bin/weston-screenshooter" >>"$state/log" 2>&1)
    mv "$tmp"/*.png "$out"; rmdir "$tmp"; echo "$out" ;;
  do) need; shift; [ "$#" -gt 0 ] || usage; on_screen "$env/bin/xdotool" "$@" ;;
  stop)
    [ ! -s "$state/apps" ] || while read -r p; do kill -- "-$p" 2>/dev/null || kill "$p" 2>/dev/null || true; done < "$state/apps"
    ! alive || kill "$(cat "$state/pid")"
    rm -rf "$state"; echo "The screen is off" ;;
  -h|--help) usage 0 ;;
  *) usage ;;
esac
