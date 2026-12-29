#!/bin/sh
# Runs a command with a Wayland display that nobody sees: `sh tools/hidden.sh dist/cube`. Needs `weston`, or its path in WESTON. Without it `xvfb-run` gives a display of X11.
. "$(dirname "$0")/env.sh"
weston="${WESTON:-weston}"
if ! command -v "$weston" > /dev/null && command -v xvfb-run > /dev/null; then
    exec env -u WAYLAND_DISPLAY SDL_VIDEODRIVER=x11 xvfb-run -a -s "-screen 0 1920x1080x24" "$@"
fi
command -v "$weston" >/dev/null || { echo "Install weston or xvfb first, or give its path in WESTON." >&2; exit 1; }
folder="$(mktemp -d)"
export XDG_RUNTIME_DIR="$folder"
printf '[core]\nidle-time=0\n[shell]\npanel-position=none\nlocking=false\n' > "$folder/weston.ini"
"$weston" --config="$folder/weston.ini" --backend=headless --renderer="${WESTON_RENDERER:-gl}" --width=1920 --height=1080 --idle-time=0 --socket=bloodbit > "$folder/log" 2>&1 &
server=$!
trap 'kill $server 2>/dev/null; wait $server 2>/dev/null; rm -r "$folder"' EXIT
for _ in $(seq 100); do [ -S "$folder/bloodbit" ] && break; sleep 0.1; done
[ -S "$folder/bloodbit" ] || { cat "$folder/log" >&2; exit 1; }
env -u DISPLAY WAYLAND_DISPLAY=bloodbit SDL_VIDEODRIVER=wayland "$@"
