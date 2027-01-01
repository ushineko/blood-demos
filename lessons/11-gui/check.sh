#!/usr/bin/env bash
# Draw the gallery in every scheme and compare exact colours, then use it in a live window.
#
# usage: lessons/11-gui/check.sh [DIRECTORY]   keeps the images in DIRECTORY
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
# shellcheck source=scripts/env.sh
source scripts/env.sh
# shellcheck source=scripts/window.sh
source scripts/window.sh
shots="${1:-$work}"
mkdir -p "$shots"

bin="$work/gallery"
blood build lessons/11-gui -o "$bin" >"$work/build.log" 2>&1 || die "the gallery does not build"

# The colours come from the Go source of fynedesygn, so this does not compare the program with itself.
desygn/schemes.sh --colours >"$work/colours"
[[ "$(wc -l <"$work/colours")" == 9 ]] || die "expected 9 schemes in the source of fynedesygn"

# The section Appearance has the window, eight normal buttons, a selected row and a selected button.
# In thousandths of the image, there must be more than 700, 15 and 8 of their colours.
draw() {
    local name="$1" image
    image="$shots/${name// /-}.png"
    "$bin" --scheme "$name" --section Appearance --headless-render "$image" --frames 2 >"$work/draw-${name// /-}.txt" 2>&1
    magick "$image" -alpha off -depth 8 -format '%c' histogram:info: | awk -v name="$name" -v window="#$2" -v button="#$3" -v selection="#$4" '
        { count = $1; sub(/:$/, "", count); total += count
          match($0, /#[0-9A-F]+/); seen[substr($0, RSTART, RLENGTH)] = count }
        END { w = 1000 * seen[window] / total; b = 1000 * seen[button] / total; s = 1000 * seen[selection] / total
              if (w > 700 && b > 15 && s > 8) exit 0
              printf "%s: per thousand, %d of %s, %d of %s, %d of %s\n", name, w, window, b, button, s, selection
              exit 1 }' >"$work/wrong-${name// /-}.log"
}
drawings=()
while IFS=$'\t' read -r name window button selection; do
    draw "$name" "$window" "$button" "$selection" &
    drawings+=("$!")
done <"$work/colours"

# The window has the size that the program asks for, so these positions are the ones in the images, at half the size.
start_compositor 1180 760
start_program "$bin"
colour() { magick "$shots/live.png" -format "%[hex:u.p{$1,$2}]" info: | cut -c1-6; }
# shows X Y COLOUR: take a screenshot, and compare one pixel.
shows() { shot live && [[ "$(colour "$1" "$2")" == "$3" ]]; }
status() { shot live && magick "$shots/live.png" -crop 1180x40+0+718 +repage -format '%#' info:; }
expect() { wait_for 10 shows "$2" "$3" "$4" || die "$1: expected #$4 at $2,$3, found #$(colour "$2" "$3")"; }

expect "the window opens on Appearance" 150 68 3DAEE9
point 150 104
expect "a row under the pointer has the hover colour" 150 104 263F4D
click 150 104
expect "a click on Widgets selects it" 150 104 3DAEE9
expect "a click on Widgets leaves Appearance" 150 68 202326
before="$(status)"
# Not F5: xdotool on Ubuntu 26.04 sends it as Alt+F5.
press ctrl+r
changed() { [[ "$(status)" != "$before" ]]; }
wait_for 10 changed || die "Ctrl+R did not change the status bar"
click 150 68
expect "a click on Appearance selects it" 150 68 3DAEE9
click 333 186
expect "a click on Breeze Light changes the window" 700 600 EFF0F1
kill -0 "$app" 2>/dev/null || die "the program stopped"
printf 'live: hover, navigation, Ctrl+R and the scheme switch work in one run of the program\n'

for drawing in "${drawings[@]}"; do wait "$drawing" || die "a scheme is drawn wrong"; done
printf 'offscreen: 9 schemes drawn with their exact window, button and selection colours\n'
