# 09: REST services

Two small services in Blood. `orders` takes an order and asks `catalog` for the price.

Run the commands from the repository root, after `source scripts/env.sh`.

```mermaid
flowchart LR
    caller["curl, or the page of lesson 10"] -->|"POST /orders"| orders
    orders -->|"GET /items/{id}, at most 1 s"| catalog
    orders --> rules["rules: price and limits"]
    api["catalog-api: the contract"] -.-> orders
    api -.-> catalog
```

Start each one in its own terminal:

```text
blood run catalog.main
blood run orders.main
curl -H 'Content-Type: application/json' -d '{"item":"pen","quantity":10}' http://127.0.0.1:8102/orders
```

`check.sh` starts both as separate processes, uses them with `curl`, then freezes and stops the catalog:

```console
$ lessons/09-rest-services/check.sh
both run:
201  {"id":"nib","name":"Nib","price_cents":90}
201  {"id":1,"item":"nib","quantity":10,"total_cents":810}
200  {"id":1,"item":"nib","quantity":10,"total_cents":810}
422  {"title":"Unprocessable Content","status":422}
the catalog is frozen:
504  {"title":"Gateway Timeout","status":504}
201  {"id":2,"item":"nib","quantity":1,"total_cents":90}
the catalog is stopped:
503  {"title":"Service Unavailable","status":503}
200  {"status":"ok"}
```

## What to look for

- **The API is a `service` with `@derive(http.Api)`.** That makes the router, the JSON conversion, a client and the URLs.
  A function in the service that no route answers is a compile error.
- **A failure has a status.** `Rejected` lists why an order can fail, and `impl http.Status` gives each reason a number.
  Input that is not the expected JSON gets 422 before the code runs.
- **The caller sets the time limit.** `orders` waits one second for the catalog. A slow catalog gives 504, a stopped one
  gives 503, and an unknown item gives 422.
- **Tests without a network.** `http.Client.Stub` answers in place of the catalog, including with a timeout.
- **`/health` does not ask the catalog.** A stopped catalog is not a reason to restart `orders`.

A package with a program cannot also be a dependency. The contract and the rules are packages of their own for that
reason.

## Limits

- **One request at a time.** A handler that waits holds up every other request. With the catalog frozen, `/health` took
  0.9 s, because an order was waiting. A real service needs `http.WorkerPool`, or a much shorter time limit. A health
  check with a limit under one second would fail here although `orders` is fine.
- **A trap stops the process.** An index outside a list ends the whole service, and not only the request.
- **No login and no TLS.** Both services listen on this machine only. Blood's TLS is not audited; see
  [lesson 06](../06-crypto-tls/README.md) for that risk and for the options in production.
- **Data is in memory.** Lesson 12 uses SQLite.
