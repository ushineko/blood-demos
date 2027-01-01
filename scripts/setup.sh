#!/usr/bin/env bash
# Check the tools the demos need, write the Clang wrapper for wgpu-native, and fetch the
# packages pinned in package.lock. A missing tool is reported and never installed.
#
# usage: scripts/setup.sh [--no-gui] [--no-browser]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
prefix="${WGPU_NATIVE_PREFIX:-$HOME/.local/wgpu-native}"
wgpu_tag="v29.0.1.1"
gui=1
browser=1
missing=0

for option in "$@"; do
    case "$option" in
        --no-gui) gui=0 ;;
        --no-browser) browser=0 ;;
        *) printf 'usage: scripts/setup.sh [--no-gui] [--no-browser]\n' >&2; exit 2 ;;
    esac
done

ok() { printf 'ok       %s\n' "$*"; }
need() { printf 'missing  %s\n' "$*" >&2; missing=1; }

have() {
    if command -v "$1" >/dev/null; then ok "$1"; else need "$1: $2"; fi
}

export PATH="$HOME/.blood/bin:$PATH"
pinned="$(sed -n 's/^ *toolchain: "\(.*\)".*/\1/p' "$root/workspace.blood")"
if ! command -v blood >/dev/null; then
    need "blood $pinned: see docs/runbook-linux.md"
else
    # With the pinned version absent, blood itself refuses to start here, and `found` stays empty.
    found="$(cd "$root"; blood --version 2>/dev/null || true)"
    found="$(awk '{print $2}' <<<"$found")"
    if [[ "$found" == "$pinned" ]]; then
        ok "blood $pinned"
    else
        need "blood $pinned (found ${found:-none}): run 'blood toolchain install $pinned'"
    fi
fi

if command -v clang >/dev/null; then
    major="$(clang -dumpversion | cut -d. -f1)"
    if ((major >= 19)); then ok "clang $major"; else need "clang 19 or newer (found $major)"; fi
else
    need "clang 19 or newer"
fi
have shellcheck "checks the scripts"
have node "runs WebAssembly in lesson 05 and the browser test in lesson 10"
have wasm-ld "links WebAssembly in lessons 05 and 10"
have curl "sends requests in lessons 09, 10 and 12"
have tmux "runs the terminal client in lesson 12"
have sqlite3 "reads the database of lesson 12"

if ((browser)); then
    # env.sh finds the browser, so both scripts agree on which one it is.
    # shellcheck source=scripts/env.sh
    source "$root/scripts/env.sh"
    if [[ -n "$CHROME" ]]; then ok "browser $CHROME"; else need "chromium: used by lesson 10, or use --no-browser"; fi
fi

if ((gui)); then
    if [[ "$(cat "$prefix/wgpu-native-meta/wgpu-native-git-tag" 2>/dev/null || true)" == "$wgpu_tag" ]]; then
        ok "wgpu-native $wgpu_tag"
    else
        need "wgpu-native $wgpu_tag in $prefix: see docs/runbook-linux.md"
    fi
    for tool in Xvfb weston xdotool magick; do
        have "$tool" "used by the window tests"
    done
fi

if ((missing)); then
    printf '\nInstall what is missing, then run this script again.\n' >&2
    exit 1
fi

if ((gui)); then
    # Blood trusts headers beside the compiler it is given, so the wrapper has to live in
    # $prefix/bin for a downloaded `ui` package to find $prefix/include.
    mkdir -p "$prefix/bin"
    cat >"$prefix/bin/wgpu-clang" <<WRAPPER
#!/bin/sh
prefix="$prefix"
exec clang -DUI_LINUX_HAS_WGPU=1 -I"\$prefix/include" -L"\$prefix/lib" -Wl,-rpath,"\$prefix/lib" "\$@"
WRAPPER
    chmod +x "$prefix/bin/wgpu-clang"
    ok "wrote $prefix/bin/wgpu-clang"
fi

cd "$root"
blood pkg fetch
printf '\nReady. Run scripts/check.sh.\n'
