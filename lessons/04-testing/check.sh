#!/usr/bin/env bash
# The tests tagged "broken" have to fail, shrink their input and print a token that replays it.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

die() { printf '%s\n%s\n' "$1" "$out" >&2; exit 1; }

# Blood remembers a failing input that it has already reduced. A new store makes it start over.
store="$(mktemp -d)"
trap 'rm -rf -- "$store"' EXIT
out="$(blood test . --tag broken --db "$store" 2>&1)" && die "the broken tests passed"
[[ "$out" == *"passed=0 failed=2 "* ]] || die "expected both broken tests to run and fail"
[[ "$out" == *"lost update after 4 steps"* ]] || die "the model gave no counterexample"

token="$(sed -n 's/^ *reduced: //p' <<<"$out")"
[[ "$token" == bt1_*_4_1_1_1_1 ]] || die "expected the input to shrink to four equal bytes"

out="$(blood test --replay "$token" 2>&1)" && die "the replayed test passed"
[[ "$out" == *"assertion_failed"* ]] || die "the replay failed for another reason"
printf 'both failures were found, and %s replays one\n' "$token"
