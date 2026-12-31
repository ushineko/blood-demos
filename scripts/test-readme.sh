#!/usr/bin/env bash
# Run the commands in a README's ```console blocks, and compare what they print with the README.
#
# usage: scripts/test-readme.sh README [--update]
#   --update  write the real output into the README
#
# A command is a line that starts with "$ ". Commands run from the repository root. Output that
# changes from run to run belongs in a ```text block, which is not checked.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
# shellcheck source=scripts/env.sh
source scripts/env.sh
if (($# < 1 || $# > 2)) || [[ "${2:---update}" != --update ]]; then
    printf 'usage: scripts/test-readme.sh README [--update]\n' >&2
    exit 2
fi
readme="$1"
# Without this, a second run reports the tests as cached and not as executed.
export BLOOD_NO_VERDICT_CACHE=1
mkdir -p build
real="$(mktemp)"
trap 'rm -f -- "$real"' EXIT

in_block=0
ran=0
while IFS= read -r line <&3; do
    if ((in_block)) && [[ "$line" != '```' ]]; then
        [[ "$line" == '$ '* ]] || continue
        printf '%s\n' "$line"
        # A command may fail on purpose. Its output is what counts.
        bash -c "${line#\$ }" 2>&1 </dev/null || true
        ran=$((ran + 1))
        continue
    fi
    if ((in_block)); then in_block=0; elif [[ "$line" == '```console' ]]; then in_block=1; fi
    printf '%s\n' "$line"
done 3<"$readme" >"$real"

if ((!ran)); then
    printf '%s has no commands to run\n' "$readme" >&2
    exit 1
fi
if [[ "${2:-}" == --update ]]; then
    cat "$real" >"$readme"
else
    diff -u --label "$readme" --label 'real output' "$readme" "$real"
fi
