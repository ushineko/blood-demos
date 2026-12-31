#!/usr/bin/env bash
# Check everything in this repository, and name whatever fails.
#
# usage: scripts/check.sh [--no-gui]
#   --no-gui  skip the native window build and its live test
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
# shellcheck source=scripts/env.sh
source scripts/env.sh
gui=1
failed=()

case "${1:-}" in
    "") ;;
    --no-gui) gui=0 ;;
    *) printf 'usage: scripts/check.sh [--no-gui]\n' >&2; exit 2 ;;
esac

logs="$(mktemp -d)"
trap 'rm -rf -- "$logs"' EXIT

# run NAME COMMAND...: run a step, and show its output only when it fails.
run() {
    local name="$1"
    shift
    if "$@" >"$logs/out" 2>&1; then
        printf 'pass  %s\n' "$name"
    else
        printf 'FAIL  %s\n' "$name"
        sed 's/^/      /' "$logs/out"
        failed+=("$name")
    fi
}

run "scripts: shellcheck" shellcheck scripts/*.sh
# `blood lint` exits 0 when it only has advice, so read its summary as well.
lint() {
    local out
    out="$(blood lint "$1" 2>&1)" || { printf '%s\n' "$out"; return 1; }
    printf '%s\n' "$out"
    [[ "$out" == *"ok: 0 lint findings"* ]]
}

for manifest in lessons/*/package.blood spikes/*/package.blood; do
    [[ -e "$manifest" ]] || continue
    dir="${manifest%/package.blood}"
    run "$dir: check" blood check "$dir"
    run "$dir: lint" lint "$dir"
    run "$dir: test" blood test "$dir"
done

if ((gui)); then
    mkdir -p build
    # A stale program must not stand in for one that no longer builds.
    rm -f build/live-window
    run "spikes/live-window: build" blood build live_window.main -o build/live-window
    run "spikes/live-window: live test" scripts/test-live-window.sh
fi

if ((${#failed[@]})); then
    printf '\n%d failed:\n' "${#failed[@]}" >&2
    printf '  %s\n' "${failed[@]}" >&2
    exit 1
fi
printf '\nAll checks passed.\n'
