#!/usr/bin/env bash
# Run both services as separate processes, use them with curl, and stop and freeze the catalog.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
mkdir -p build
# Two runs at the same time must not share programs or logs.
out="$(mktemp -d build/services.XXXXXX)"

catalog=""
orders=""
# shellcheck disable=SC2317,SC2329 # The trap calls it. A frozen process has to continue before it can stop.
clean_up() {
    local pid
    for pid in $catalog $orders; do
        kill -CONT "$pid" 2>/dev/null || true
        kill "$pid" 2>/dev/null || true
    done
    rm -rf -- "$out"
}
trap clean_up EXIT

blood build catalog.main -o "$out/catalog" >"$out/catalog.build" 2>&1 & catalog_build=$!
blood build orders.main -o "$out/orders" >"$out/orders.build" 2>&1 & orders_build=$!
wait "$catalog_build" || { cat "$out/catalog.build" >&2; exit 1; }
wait "$orders_build" || { cat "$out/orders.build" >&2; exit 1; }

# address NAME: wait until the service has printed its address, and print it. Port 0 means any free port.
address() {
    local _
    for _ in {1..100}; do
        if grep -om1 'http://.*' "$out/$1.log"; then return; fi
        sleep 0.05
    done
    printf '%s did not start\n' "$1" >&2
    return 1
}

# expect STATUS TEXT CURL-ARGUMENTS...: send a request, and compare the status and part of the body.
expect() {
    local status="$1" text="$2" answer
    shift 2
    answer="$(curl -sS -m 10 -w '\n%{http_code}' -H 'Content-Type: application/json' "$@")"
    printf '%s  %s\n' "$status" "${answer%$'\n'*}"
    [[ "${answer##*$'\n'}" == "$status" && "$answer" == *"$text"* ]] ||
        { printf 'expected %s with "%s", got: %s\n' "$status" "$text" "$answer" >&2; exit 1; }
}

"$out/catalog" 0 2>"$out/catalog.log" & catalog=$!
catalog_url="$(address catalog)"
"$out/orders" 0 "$catalog_url" 2>"$out/orders.log" & orders=$!
orders_url="$(address orders)"

echo "both run:"
expect 201 '"id":"nib"' "$catalog_url/items" -d '{"id":"nib","name":"Nib","price_cents":90}'
expect 201 '"total_cents":810' "$orders_url/orders" -d '{"item":"nib","quantity":10}'
expect 200 '"total_cents":810' "$orders_url/orders/1"
expect 422 "" "$orders_url/orders" -d '{"item":"hat","quantity":1}'

echo "the catalog is frozen:"
kill -STOP "$catalog"
started="$(date +%s%N)"
expect 504 "" "$orders_url/orders" -d '{"item":"nib","quantity":1}'
waited=$((($(date +%s%N) - started) / 1000000))
kill -CONT "$catalog"
((waited >= 900 && waited < 3000)) || { printf 'the timeout is 1000 ms, but it took %d ms\n' "$waited" >&2; exit 1; }
expect 201 '"id":2' "$orders_url/orders" -d '{"item":"nib","quantity":1}'

echo "the catalog is stopped:"
kill "$catalog"
wait "$catalog" || { echo "the catalog did not stop cleanly" >&2; exit 1; }
catalog=""
expect 503 "" "$orders_url/orders" -d '{"item":"nib","quantity":1}'
expect 200 '"status":"ok"' "$orders_url/health"

kill -INT "$orders"
wait "$orders" || { echo "orders did not stop cleanly" >&2; exit 1; }
orders=""
