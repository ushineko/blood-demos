# shellcheck shell=bash
# Put the pinned Blood compiler and the wgpu-native wrapper in the current shell:
#   source scripts/env.sh
# It changes this shell only and edits no startup file.
export PATH="$HOME/.blood/bin:$PATH"
# Without wgpu-native, Blood uses the plain clang. Only the programs with a window need the wrapper.
wgpu_clang="${WGPU_NATIVE_PREFIX:-$HOME/.local/wgpu-native}/bin/wgpu-clang"
if [ -x "$wgpu_clang" ]; then export BLOOD_CC="$wgpu_clang"; fi
unset wgpu_clang
# The browser for lesson 10. Set CHROME to use another one.
if [ -z "${CHROME:-}" ]; then
    CHROME="$(command -v chromium || command -v chromium-browser || command -v google-chrome || true)"
    export CHROME
fi
