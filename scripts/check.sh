#!/usr/bin/env bash
# Check everything in this repository, and name whatever fails.
#
# usage: scripts/check.sh [--no-gui] [--no-browser]
#   --no-gui      skip everything that needs wgpu-native: desygn, lesson 11, the packages in spikes/ and the window tests
#   --no-browser  skip the test of lesson 10 that needs Chromium
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
# shellcheck source=scripts/env.sh
source scripts/env.sh
gui=1
browser=1

for option in "$@"; do
    case "$option" in
        --no-gui) gui=0 ;;
        --no-browser) browser=0 ;;
        *) printf 'usage: scripts/check.sh [--no-gui] [--no-browser]\n' >&2; exit 2 ;;
    esac
done

logs="$(mktemp -d)"
trap 'rm -rf -- "$logs"' EXIT

# run NAME COMMAND...: run a step, and show its output only when it fails.
run() {
    local name="$1" out
    shift
    if out="$("$@" 2>&1)"; then
        printf 'pass  %s\n' "$name"
    else
        printf 'FAIL  %s\n' "$name"
        printf '      %s\n' "${out//$'\n'/$'\n'      }"
    fi
}

# `blood lint` exits 0 when it only has advice, so read its summary as well.
lint() {
    local out
    out="$(blood lint "$1" 2>&1)" || { printf '%s\n' "$out"; return 1; }
    printf '%s\n' "$out"
    [[ "$out" == *"ok: 0 lint findings"* ]]
}

# Tests tagged "vm" or "broken" need special handling, and the lesson's own check.sh runs them.
check_package() {
    local dir="$1"
    run "$dir: check" blood check "$dir"
    run "$dir: lint" lint "$dir"
    run "$dir: test" blood test "$dir" --skip-tag vm --skip-tag broken
    if [[ -d "$dir/refused" ]]; then run "$dir: refused programs" scripts/refused.sh "$dir"; fi
}

# A lesson can hold several packages. Its README and its check.sh cover all of them.
check_lesson() {
    local dir="$1"
    if [[ "$dir" == lessons/10-web-ui ]] && ((!browser)); then
        printf 'skip  %s: check.sh\n' "$dir"
    elif [[ -x "$dir/check.sh" ]]; then
        run "$dir: check.sh" "$dir/check.sh"
    fi
    run "$dir: has a README" test -f "$dir/README.md"
    if grep -qs '^```console$' "$dir/README.md"; then run "$dir: README" scripts/test-readme.sh "$dir/README.md"; fi
}

check_window() {
    mkdir -p build
    # A stale program must not stand in for one that no longer builds.
    rm -f build/live-window
    run "spikes/live-window: build" blood build live_window.main -o build/live-window
    run "spikes/live-window: live test" scripts/test-live-window.sh
}

# The packages do not depend on each other, so they are checked at the same time.
shopt -s nullglob
jobs=()
run "scripts: shellcheck" shellcheck -x scripts/*.sh lessons/*/*.sh desygn/*.sh >"$logs/00"
run "desygn: colours equal fynedesygn" desygn/schemes.sh >"$logs/05"
packages=()
lessons=()
for dir in lessons/*; do
    if [[ "$dir" == lessons/11-gui ]] && ((!gui)); then continue; fi
    packages+=("$dir"/package.blood "$dir"/*/package.blood)
    lessons+=("$dir")
done
if ((gui)); then
    packages+=(desygn/package.blood spikes/*/package.blood)
    lessons+=(spikes/*)
else
    printf 'skip  desygn, lessons/11-gui, spikes\n' >"$logs/06"
fi
for manifest in "${packages[@]}"; do
    dir="${manifest%/package.blood}"
    check_package "$dir" >"$logs/10-${dir//\//-}" &
    jobs+=("$!=$dir")
done
# This lesson measures a timeout, so it runs when the machine is free again.
timed=lessons/09-rest-services
for dir in "${lessons[@]}"; do
    if [[ "$dir" == "$timed" ]]; then continue; fi
    check_lesson "$dir" >"$logs/10-${dir//\//-}-lesson" &
    jobs+=("$!=$dir")
done
if ((gui)); then
    check_window >"$logs/20-window" &
    jobs+=("$!=spikes/live-window: window")
fi
for job in "${jobs[@]}"; do
    # A job that stops early must not look like one that passed.
    wait "${job%%=*}" || printf 'FAIL  %s: the check itself stopped\n' "${job#*=}" >>"$logs/30-stopped"
done
check_lesson "$timed" >"$logs/10-${timed//\//-}-lesson"

cat "$logs"/*
mapfile -t failed < <(sed -n 's/^FAIL  //p' "$logs"/*)

if ((${#failed[@]})); then
    printf '\n%d failed:\n' "${#failed[@]}" >&2
    printf '  %s\n' "${failed[@]}" >&2
    exit 1
fi
printf '\nAll checks passed.\n'
