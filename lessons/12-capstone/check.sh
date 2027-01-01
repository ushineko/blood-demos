#!/usr/bin/env bash
# Run the tracker's server with a real database file, and use it with curl and with both clients.
#
# usage: lessons/12-capstone/check.sh [--no-gui] [DIRECTORY]   keeps the screenshots in DIRECTORY
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
# shellcheck source=scripts/env.sh
source scripts/env.sh
# shellcheck source=scripts/window.sh
source scripts/window.sh
gui=1
if [[ "${1:-}" == --no-gui ]]; then gui=0; shift; fi
shots="${1:-$work}"
mkdir -p "$shots"

# A socket of its own keeps this tmux away from the sessions of the user.
terminal() { tmux -S "$work/tmux" -f /dev/null "$@"; }
# shellcheck disable=SC2317,SC2329 # The trap calls it.
end() { terminal kill-server 2>/dev/null || true; cleanup; }
trap end EXIT
command -v tmux >/dev/null || die "tmux is not installed"

builds=()
build() { blood build "$1.main" -o "$work/$1" >"$work/build-$1.log" 2>&1 & builds+=("$!=$1"); }
build tracker
build tracker_tui
if ((gui)); then build tracker_gui; fi
for job in "${builds[@]}"; do wait "${job%%=*}" || die "${job#*=} does not build"; done

# start_server PORT: port 0 means any free port. $url is the address, and $server the process id.
start_server() {
    : >"$work/server.log"
    "$work/tracker" "$1" "$work/tracker.db" 2>"$work/server.log" &
    server=$!
    pids+=("$server")
    wait_for 10 grep -q 'http://' "$work/server.log" || die "the server did not start"
    url="$(grep -om1 'http://[0-9.:]*' "$work/server.log")"
}
stop_server() { kill -INT "$server"; wait "$server" || die "the server did not stop cleanly"; }

# expect STATUS BODY CURL-ARGUMENTS...: send a request, and compare the status and the whole body.
expect() {
    local status="$1" body="$2" answer
    shift 2
    answer="$(curl -sS -m 10 -w '\n%{http_code}' -H 'Content-Type: application/json' "$@")"
    [[ "$answer" == "$body"$'\n'"$status" ]] || die "expected $status $body, got: $answer"
    printf '%s  %s\n' "$status" "$body"
}
stored() { grep -qxF "$1" <<<"$(sqlite3 -readonly "$work/tracker.db" "SELECT id, title, done FROM tasks")"; }
screen() { terminal capture-pane -p -t tracker; }
on_screen() { grep -qF -- "$1" <<<"$(screen)"; }
see() { wait_for 10 on_screen "$1" || { screen >&2; die "the terminal client does not show: $1"; }; }

echo "the server keeps tasks in a file:"
start_server 0
port="${url##*:}"
expect 201 '{"id":1,"title":"Buy ink","done":false}' "$url/tasks" -d '{"title":"Buy ink"}'
expect 200 '{"id":1,"title":"Buy ink","done":true}' -X PUT "$url/tasks/1" -d '{"done":true}'
stop_server
start_server "$port"
expect 200 '[{"id":1,"title":"Buy ink","done":true}]' "$url/tasks"
stored '1|Buy ink|1' || die "the database file does not hold the task"

echo "the terminal client:"
terminal new-session -d -s tracker -x 80 -y 20 "$work/tracker_tui $url"
see '[x] #1 Buy ink'
terminal send-keys -t tracker -l 'Fill the pen'
terminal send-keys -t tracker Enter
see '[ ] #2 Fill the pen'
see 'Added #2.'
stored '2|Fill the pen|0' || die "the task of the terminal client is not in the database"
echo "  adds a task and shows it"
stop_server
terminal send-keys -t tracker C-r
see "Error: The server at $url cannot be reached."
see '[ ] #2 Fill the pen'
start_server "$port"
terminal send-keys -t tracker C-r
see 'Loaded.'
echo "  explains that the server is gone, keeps the list, and works again after a restart"

if ((gui)); then
    echo "the desktop client:"
    start_compositor 1180 760
    start_program "$work/tracker_gui" "$url"
    colour() { magick "$shots/live.png" -format "%[hex:u.p{$1,$2}]" info: | cut -c1-6; }
    shows() { shot live && [[ "$(colour "$1" "$2")" == "$3" ]]; }
    # The row of the selected section has the accent colour of Breeze Dark.
    wait_for 10 shows 150 68 3DAEE9 || die "the window did not open"
    click 600 158
    DISPLAY="$display" xdotool type --delay 20 'Sharpen'
    press Return
    wait_for 10 stored '3|Sharpen|0' || die "the task of the desktop client is not in the database"
    # The second row of the list is the new task, and its button has the button colour. A click on it reaches task 3.
    # The place is right of the button's text, so it does not depend on the font.
    wait_for 10 shows 1170 224 292C30 ||
        die "the desktop client does not show its new task: #$(colour 1170 224) where its button should be"
    shot added
    click 1150 224
    wait_for 10 stored '3|Sharpen|1' || die "the button of the new task does not mark it as done"
    terminal send-keys -t tracker C-r
    see '[x] #3 Sharpen'
    echo "  adds a task, shows it and marks it as done, and the terminal client sees that after a reload"
    kill -0 "$app" 2>/dev/null || die "the desktop client stopped"
fi
terminal send-keys -t tracker Escape
gone() { ! terminal has-session -t tracker; }
wait_for 10 gone || die "Esc did not end the terminal client"
stop_server
