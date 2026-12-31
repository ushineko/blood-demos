#!/usr/bin/env bash
# Build the Blood library for C and for WebAssembly, use it from both, and check the answers.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
here="lessons/05-bindings/blood-library"
mkdir -p build
# Two runs at the same time must not share programs or logs.
out="$(mktemp -d build/words.XXXXXX)"
trap 'rm -rf -- "$out"' EXIT

native() {
    blood build words --release --emit staticlib --emit-header "$out/words.h" -o "$out/libwords.a"
    clang -Wall -Wextra -Werror -I"$out" "$here/host.c" "$out/libwords.a" -pthread -o "$out/host"
}
wasm() { blood build words --release --target wasm32-unknown-unknown --emit cdylib -o "$out/words.wasm"; }

native >"$out/native.log" 2>&1 & native_job=$!
wasm >"$out/wasm.log" 2>&1 & wasm_job=$!
wait "$native_job" || { cat "$out/native.log" >&2; exit 1; }
wait "$wasm_job" || { cat "$out/wasm.log" >&2; exit 1; }

# expect NAME OUTPUT LINE...: print the output, and fail unless it has every line.
expect() {
    local name="$1" text="$2" line
    printf 'from %s:\n%s\n' "$name" "$text"
    shift 2
    for line in "$@"; do
        grep -qxF -- "$line" <<<"$text" || { printf '%s did not print: %s\n' "$name" "$line" >&2; exit 1; }
    done
}

expect C "$("$out/host")" "words: 5" "longest: compiled (8)" \
    "average of nothing: 0, trap code set" "words on 4 threads: 12"
expect Node "$(node "$here/host.mjs" "$out/words.wasm")" "words: 5n" "longest: compiled (8)" \
    "average of nothing: RuntimeError"
