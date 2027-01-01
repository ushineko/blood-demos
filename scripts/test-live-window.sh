#!/usr/bin/env bash
# Click the live-window spike through a real Wayland compositor and check what it stored.
#
# scripts/window.sh sends the clicks. sqlite3 then reads the database, which is a different
# implementation from Blood's own.
#
# usage: scripts/test-live-window.sh [SCREENSHOT_DIR]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bin="$root/build/live-window"
# shellcheck source=scripts/window.sh
source "$root/scripts/window.sh"
shots="${1:-$work}"

count() { sqlite3 "$work/clicks.db" 'SELECT count(*) FROM clicks'; }
count_is() { [[ "$(count)" == "$1" ]]; }
pixel() { magick "$shots/$1.png" -format '%[hex:u.p{400,560}]' info:; }

command -v sqlite3 >/dev/null || die "sqlite3 is not installed"
[[ -x "$bin" ]] || die "$bin is missing; run scripts/check.sh first"
mkdir -p "$shots"

start_compositor 800 600
start_program "$bin" "$work/clicks.db"
wait_for 10 count_is 0 || die "the program did not create its database"
sleep 2
kill -0 "$app" 2>/dev/null || die "the program exited early"
shot before

# The window fills the 800x600 output: the first button is at y 48 to 108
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
