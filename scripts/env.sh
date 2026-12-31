# shellcheck shell=bash
# Put the pinned Blood compiler and the wgpu-native wrapper in the current shell:
#   source scripts/env.sh
# It changes this shell only and edits no startup file.
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_CC="${WGPU_NATIVE_PREFIX:-$HOME/.local/wgpu-native}/bin/wgpu-clang"
