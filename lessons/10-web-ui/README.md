# 10: A web frontend

A plain HTML page for the services of lesson 09. The rules for an order are the same Blood code in the service and in the
page, where they run as WebAssembly.

```text
lessons/10-web-ui/start.sh
```

This builds and starts both services and the web server, and prints the address to open. Ctrl-C stops all three.

```mermaid
flowchart LR
    page["page/: HTML, CSS, JavaScript"] --> wasm["rules.wasm"]
    page -->|"/api/..."| server["server: shop_web"]
    server --> orders
    server --> catalog
    orders --> rules["lesson 09: shop_rules"]
    wasm -.->|"built from"| rules
```

`check.sh` uses the page in a real Chromium. It types a quantity, sends the order with the Enter key and reads the
table. It then freezes the catalog and checks the message.

```text
$ lessons/10-web-ui/check.sh
ok  the items come from the catalog
ok  a name with HTML in it is shown as text
ok  the page refuses 101 with the Blood rule
ok  the page shows the discounted total
ok  the new order is in the table
ok  the page says so
ok  the order is still there after a reload
ok  a frozen catalog gives a message
ok  no message moved the page
ok  the orders service has the order
```

## What to look for

- **One rule, two places.** `rules-wasm/` is a thin layer over `shop_rules`. The page answers at once, and the service
  still checks every order, because a page can be bypassed.
- **One address for the page.** The web server passes `/api/...` on to the services, so they need no permission for
  requests from other sites.
- **Three guards in the server.** It serves four files that it read at the start, so a request cannot name another file.
  Its content policy stops scripts from anywhere else. It accepts an order only as JSON, which another site cannot send
  without permission.
- **Names are set as text.** The test adds an item called `<img src=x>`.
- **The look follows fynedesygn.** The colours are Breeze Light and Breeze Dark, chosen by the system setting. Messages
  have their space from the start, so nothing on the page moves.

## Why not Blood's own UI in the browser

Blood's `ui` package can also draw in a browser (`ui.web`). A plain page was chosen here because the browser then supplies
form controls, text selection and accessibility. Lesson 11 uses `ui` for a desktop program.

## Limits

- The page needs JavaScript and WebAssembly, and a browser from 2024 or later for `light-dark()` in the CSS.
- The web server has the one-request-at-a-time limit of [lesson 09](../09-rest-services/README.md).
- There is no login.
