#!/usr/bin/env bash
# Show that the compiler refuses the programs in LESSON/refused.
#
# usage: scripts/refused.sh LESSON        check every program
#        scripts/refused.sh LESSON NAME   print what the compiler says about one
#
# Each program is added to a temporary copy of the lesson. Its first line, `// refused: TEXT`,
# holds the text that the compiler has to print.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
# shellcheck source=scripts/env.sh
source scripts/env.sh
if (($# < 1 || $# > 2)); then
    printf 'usage: scripts/refused.sh LESSON [NAME]\n' >&2
    exit 2
fi
lesson="${1%/}"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

# refuse FILE: print the compiler's answer, and succeed only if it refused the program.
refuse() {
    local dir
    dir="$work/$(basename "$1" .blood.txt)"
    mkdir "$dir"
    cp -R "$lesson" "$dir/lesson"
    cp "$1" "$dir/lesson/refused.blood"
    printf 'Workspace { %s, members: ["lesson"] }\n' "$(grep -o 'toolchain: "[^"]*"' workspace.blood)" \
        >"$dir/workspace.blood"
    # Without --db, Blood keeps a cache in ~/.cache/blood for every temporary directory.
    ! (cd "$dir" && blood check lesson --db "$dir/db" 2>&1)
}

if (($# == 2)); then
    refuse "$lesson/refused/$2.blood.txt"
    exit
fi

bad=0
for file in "$lesson"/refused/*.blood.txt; do
    want="$(sed -n '1s|^// refused: ||p' "$file")"
    if out="$(refuse "$file")" && [[ -n "$want" && "$out" == *"$want"* ]]; then
        printf 'refused  %s: %s\n' "$(basename "$file" .blood.txt)" "$want"
    else
        printf 'WRONG    %s: expected "%s", got:\n%s\n' "$file" "$want" "$out" >&2
        bad=1
    fi
done
exit "$bad"
