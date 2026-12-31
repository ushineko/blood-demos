#!/usr/bin/env bash
# Click the live-window spike through a real Wayland compositor and check what it stored.
#
# Weston runs inside Xvfb, so nothing opens on the desktop and no real pointer moves. xdotool
# clicks the Weston window; Weston passes the click to the program as Wayland input. sqlite3
# then reads the database, which is a different implementation from Blood's own.
#
# usage: scripts/test-live-window.sh [SCREENSHOT_DIR]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bin="$root/build/live-window"
work="$(mktemp -d)"
shots="${1:-$work}"
display=":$((RANDOM % 400 + 500))"
pids=()

cleanup() {
    local i
    for ((i = ${#pids[@]} - 1; i >= 0; i--)); do
        kill "${pids[i]}" 2>/dev/null || true
        wait "${pids[i]}" 2>/dev/null || true
    done
    rm -rf -- "$work"
}
trap cleanup EXIT

die() {
    tail -n 8 "$work"/*.log >&2 || true
    printf '\ntest-live-window: %s\n' "$*" >&2
    exit 1
}

# wait_for SECONDS COMMAND...: poll until the command succeeds.
wait_for() {
    local tries=$(($1 * 10))
    shift
    while ! "$@" >/dev/null 2>&1; do
        ((tries-- > 0)) || return 1
        sleep 0.1
    done
}

count() { sqlite3 "$work/clicks.db" 'SELECT count(*) FROM clicks'; }
count_is() { [[ "$(count)" == "$1" ]]; }
click() { DISPLAY="$display" xdotool mousemove "$1" "$2" sleep 0.2 click 1; }
shot() { DISPLAY="$display" magick import -window root "$shots/$1.png"; }
pixel() { magick "$shots/$1.png" -format '%[hex:u.p{400,560}]' info:; }

for tool in Xvfb weston xdotool sqlite3 magick; do
    command -v "$tool" >/dev/null || die "$tool is not installed"
done
[[ -x "$bin" ]] || die "$bin is missing; run scripts/check.sh first"
mkdir -p "$shots"

# A private runtime directory keeps the socket away from the desktop's own compositor.
export XDG_RUNTIME_DIR="$work/run"
mkdir -m 0700 "$XDG_RUNTIME_DIR"
printf '[shell]\npanel-position=none\nbackground-color=0xff000000\n' >"$work/weston.ini"

Xvfb "$display" -screen 0 800x600x24 >"$work/xvfb.log" 2>&1 &
pids+=("$!")
wait_for 10 env DISPLAY="$display" xdotool getdisplaygeometry || die "Xvfb did not start"

env -u WAYLAND_DISPLAY DISPLAY="$display" weston --backend=x11 --shell=kiosk --width=800 --height=600 \
    --socket=blood-test --config="$work/weston.ini" >"$work/weston.log" 2>&1 &
pids+=("$!")
wait_for 10 test -S "$XDG_RUNTIME_DIR/blood-test" || die "Weston did not start"

env -u DISPLAY WAYLAND_DISPLAY=blood-test "$bin" "$work/clicks.db" >"$work/app.log" 2>&1 &
app=$!
pids+=("$app")
wait_for 10 count_is 0 || die "the program did not create its database"
sleep 2
kill -0 "$app" 2>/dev/null || die "the program exited early"
shot before

# The kiosk shell makes the window fill the 800x600 output: the first button is at y 48 to 108
# and the second at y 120 to 180, after 20 of padding, one line of text and a gap of 12.
click 400 80
wait_for 5 count_is 1 || die "the first click stored $(count) rows, expected 1"
click 400 80
wait_for 5 count_is 2 || die "the second click stored $(count) rows, expected 2"
click 400 150
sleep 1
shot after
[[ "$(count)" == 2 ]] || die "switching scheme changed the stored count"
before="$(pixel before)"
after="$(pixel after)"
[[ "${before:0:6}" == 202326 ]] || die "expected the dark background 202326, found $before"
[[ "${after:0:6}" == EFF0F1 ]] || die "expected the light background EFF0F1, found $after"

printf 'live window: 2 clicks stored in SQLite, scheme switched from dark to light\n'
