#!/usr/bin/env bash
# Compare the palettes in schemes.blood with fynedesygn's Go source.
#
# usage: desygn/schemes.sh            fail when schemes.blood differs from the source
#        desygn/schemes.sh --update   write schemes.blood from the source
#        desygn/schemes.sh --colours  print each scheme's name, window, button and selection colour
#
# The source comes from GitHub at the commit below, once, and is kept in build/. FYNEDESYGN names a
# checkout to read in its place.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
commit="adf31c27af7cbe55503d5bbc510d0a711f6fb960"
files=(palette.go schemes_kde.go schemes_win11.go schemes_mac.go)

if [[ -n "${FYNEDESYGN:-}" ]]; then
    source="$FYNEDESYGN/theme"
else
    source="build/fynedesygn-$commit"
    mkdir -p "$source"
    for file in "${files[@]}"; do
        [[ -s "$source/$file" ]] && continue
        # A download that stops half way must not look like a finished one, and neither must a second run.
        part="$(mktemp "$source/$file.XXXXXX")"
        curl -fsSL -o "$part" "https://raw.githubusercontent.com/ushineko/fynedesygn/$commit/theme/$file"
        mv "$part" "$source/$file"
    done
fi

# One line for each field: SCHEME FIELD VALUE, in the order the Go source declares.
fields() {
    awk '
        { sub(/\/\/.*/, "") }
        /^\t[a-z]+(Radius|Padding) +float32 = / { size[$1] = $4 }
        /^var [A-Za-z0-9]+ = Palette\{/ { scheme = $2 }
        /^}/ { scheme = "" }
        scheme {
            line = $0
            while (match(line, /[A-Z][A-Za-z]*: *(RGB\([0-9, ]+\)|"[^"]*"|[A-Za-z0-9.]+)/)) {
                pair = substr(line, RSTART, RLENGTH)
                line = substr(line, RSTART + RLENGTH)
                colon = index(pair, ":")
                name = substr(pair, 1, colon - 1)
                value = substr(pair, colon + 1)
                sub(/^ +/, "", value)
                if (value in size) value = size[value]
                print scheme "\t" name "\t" value
            }
        }' "${files[@]/#/$source/}"
}
order="$(awk '/^func schemes\(\)/ {on = 1} on && /^\t\t/ {gsub(/[\t,]/, " "); print} on && /^}/ {exit}' "$source/palette.go")"

blood_source() {
    printf '/// The colour schemes of fynedesygn. Written by schemes.sh from commit %s.\n' "${commit:0:7}"
    printf "/// To change it, change the commit in schemes.sh and run it with --update.\nnamespace desygn\n\n"
    printf 'priv fn rgb(r: u8, g: u8, b: u8) -> ui.Color { ui.Color.srgb(r, g, b, 1.0) }\n\n'
    printf '/// Every scheme, in the order a picker offers them.\npub fn schemes() -> Vec<Palette> {\n    [\n'
    fields | awk -F'\t' -v order="$order" '
        function snake(name) {
            gsub(/BG/, "_bg", name); gsub(/FG/, "_fg", name)
            name = tolower(substr(name, 1, 1)) substr(name, 2)
            gsub(/A/, "_a", name)
            return name
        }
        { value = $3; sub(/^RGB/, "rgb", value)
          if (value ~ /^[0-9]+$/) value = value ".0"
          body[$1] = body[$1] "            " snake($2) ": " value ",\n" }
        END { n = split(order, names, " ")
              for (i = 1; i <= n; i++) printf "        Palette {\n%s        },\n", body[names[i]] }'
    printf '    ]\n}\n'
}

case "${1:-}" in
    "") diff -u --label schemes.blood --label "fynedesygn ${commit:0:7}" desygn/schemes.blood <(blood_source) ;;
    --update) blood_source >desygn/schemes.blood ;;
    --colours)
        fields | awk -F'\t' '
            function hex(rgb) { split(rgb, c, /[^0-9]+/); return sprintf("%02X%02X%02X", c[2], c[3], c[4]) }
            $2 == "Name" { name[$1] = $3; gsub(/"/, "", name[$1]) }
            $2 == "WindowBG" { window[$1] = hex($3) }
            $2 == "ButtonBG" { button[$1] = hex($3) }
            $2 == "SelectionBG" { print name[$1] "\t" window[$1] "\t" button[$1] "\t" hex($3) }' ;;
    *) printf 'usage: desygn/schemes.sh [--update | --colours]\n' >&2; exit 2 ;;
esac
