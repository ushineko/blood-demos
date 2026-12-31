#!/usr/bin/env bash
# Build and start the two services and the web server. Ctrl-C stops all three.
#
# usage: lessons/10-web-ui/start.sh [WEB_PORT]    default: 8100. 0 means any free port.
#        CHECK=1 lessons/10-web-ui/start.sh 0     run the browser test in place of waiting
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
# shellcheck source=scripts/env.sh
source scripts/env.sh
here="lessons/10-web-ui"
mkdir -p build
# Two runs at the same time must not share programs or logs.
out="$(mktemp -d build/web.XXXXXX)"

pids=()
# shellcheck disable=SC2317,SC2329 # The trap calls it. A frozen process has to continue before it can stop.
clean_up() {
    local pid
    for pid in "${pids[@]}"; do
        kill -CONT "$pid" 2>/dev/null || true
        kill "$pid" 2>/dev/null || true
    done
    rm -rf -- "$out"
}
trap clean_up EXIT

builds=()
build() {
    blood build "$@" >"$out/$1.build" 2>&1 &
    builds+=("$!=$out/$1.build")
}
build catalog.main -o "$out/catalog"
build orders.main -o "$out/orders"
build shop_web.main -o "$out/server"
build shop_rules_wasm --release --target wasm32-unknown-unknown --emit cdylib -o "$out/rules.wasm"
for job in "${builds[@]}"; do
    wait "${job%%=*}" || { cat "${job#*=}" >&2; exit 1; }
done

# start NAME ARGUMENTS...: start a program, and put the address it prints into `address`.
start() {
    local name="$1" _
    shift
    "$out/$name" "$@" 2>"$out/$name.log" &
    pids+=("$!")
    for _ in {1..100}; do
        if address="$(grep -om1 'http://.*' "$out/$name.log")"; then return; fi
        sleep 0.05
    done
    printf '%s did not start:\n' "$name" >&2
    cat "$out/$name.log" >&2
    return 1
}
start catalog 0; catalog="$address"
start orders 0 "$catalog"; orders="$address"
start server "${1:-8100}" "$catalog" "$orders" "$out/rules.wasm"

if [[ -z "${CHECK:-}" ]]; then
    printf 'Open %s in a browser. Ctrl-C stops it.\n' "$address"
    wait
    exit
fi

curl -sSf -o /dev/null -H 'Content-Type: application/json' "$catalog/items" \
    -d '{"id":"odd","name":"<img src=x>","price_cents":1}'
node "$here/browser-test.mjs" "$address" "${pids[0]}" build/web-page.png
# The page's order has to be in the service, and not only on the screen.
stored="$(curl -sS "$orders/orders/1")"
[[ "$stored" == '{"id":1,"item":"pen","quantity":10,"total_cents":2250}' ]] ||
    { printf 'the service does not have the order: %s\n' "$stored" >&2; exit 1; }
echo "ok  the orders service has the order"
