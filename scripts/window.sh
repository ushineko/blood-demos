#!/usr/bin/env bash
# Functions for tests that click a real window. Source this file; it does nothing when run.
#
# Weston runs inside Xvfb, so nothing opens on the desktop and no real pointer moves. xdotool sends
# input to the Weston window, and Weston passes it to the program as Wayland input.
#
# The caller gets $work, a directory that is deleted at the end, and sets $shots, where screenshots go.

work="$(mktemp -d)"
shots="$work"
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
    printf '\n%s: %s\n' "$(basename "$0" .sh)" "$*" >&2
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

point() { DISPLAY="$display" xdotool mousemove "$1" "$2"; }
click() { DISPLAY="$display" xdotool mousemove "$1" "$2" sleep 0.2 click 1; }
press() { DISPLAY="$display" xdotool key "$1"; }
shot() { DISPLAY="$display" magick import -window root "$shots/$1.png"; }

# start_compositor WIDTH HEIGHT: the kiosk shell makes a window fill the whole output.
start_compositor() {
    local tool
    for tool in Xvfb weston xdotool magick; do
        command -v "$tool" >/dev/null || die "$tool is not installed"
    done
    # A private runtime directory keeps the socket away from the desktop's own compositor.
    export XDG_RUNTIME_DIR="$work/run"
    mkdir -m 0700 "$XDG_RUNTIME_DIR"
    printf '[shell]\npanel-position=none\nbackground-color=0xff000000\n' >"$work/weston.ini"

    Xvfb "$display" -screen 0 "$1x$2x24" >"$work/xvfb.log" 2>&1 &
    pids+=("$!")
    wait_for 10 env DISPLAY="$display" xdotool getdisplaygeometry || die "Xvfb did not start"

    env -u WAYLAND_DISPLAY DISPLAY="$display" weston --backend=x11 --shell=kiosk --width="$1" --height="$2" \
        --socket=blood-test --config="$work/weston.ini" >"$work/weston.log" 2>&1 &
    pids+=("$!")
    wait_for 10 test -S "$XDG_RUNTIME_DIR/blood-test" || die "Weston did not start"
}

# start_program COMMAND...: run a program in the compositor. $app is its process id.
start_program() {
    env -u DISPLAY WAYLAND_DISPLAY=blood-test "$@" >"$work/app.log" 2>&1 &
    app=$!
    pids+=("$app")
}
