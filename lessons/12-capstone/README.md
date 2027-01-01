# 12: A tracker with two clients

Everything from the earlier lessons in one small system: a server that keeps tasks in a SQLite file, a client with a
window, and a client for the terminal.

Run the commands from the repository root, after `source scripts/env.sh`.

```mermaid
flowchart LR
    gui["gui: window, drawn with desygn"] --> client
    tui["tui: terminal"] --> client
    client["client: list, requests, worker"] -->|"JSON over HTTP"| server
    curl -->|"JSON over HTTP"| server
    server -->|SQL| db[("tracker.db")]
    api["api: the contract"] -.-> client
    api -.-> server
```

Start each one in its own terminal. The server creates `tracker.db` in the current directory.

```text
blood run tracker.main
blood run tracker_tui.main
blood run tracker_gui.main
```

`check.sh` does the same by itself. It restarts the server, types into the terminal client in `tmux`, and, without
`--no-gui`, clicks the window in a compositor that opens nothing on the desktop.

```console
$ lessons/12-capstone/check.sh --no-gui
the server keeps tasks in a file:
201  {"id":1,"title":"Buy ink","done":false}
200  {"id":1,"title":"Buy ink","done":true}
200  [{"id":1,"title":"Buy ink","done":true}]
the terminal client:
  adds a task and shows it
  explains that the server is gone, keeps the list, and works again after a restart
```

## What to look for

- **One contract, three programs.** `api` holds the types, the URLs and the rule for a title. The server applies the rule
  to what it gets, and the clients use the same function before they send.
- **The interface does not wait for the network.** `client` runs the requests in a task of its own. The terminal client is
  woken when an answer arrives. The event loop that `ui` offers takes no messages from another task, so the window looks
  for an answer every 50 ms while a request runs.
- **The clients share everything that does not draw.** `Board` knows the tasks, allows one request at a time and keeps the
  old list after a failure. Its tests need no window, terminal or network.
- **A failure says what is known.** When an answer does not come in time, the server may still have stored the change, and
  the text says so. A typed title stays in the field until the server confirms it.
- **Text from others is not trusted.** A title is a parameter of the SQL statement and never part of it. The terminal client
  draws it with `text_untrusted`, so a title cannot send control codes to the terminal.
- **Errors stay inside.** When SQLite fails, the client gets status 500 and the cause goes to the server's log.

## Limits

- **No login and no TLS.** The server listens on this machine only, and every program on it can read and change the tasks.
  Blood's TLS is not audited; see [lesson 06](../06-crypto-tls/README.md) for that risk and for the options in production.
- **No updates from the server.** A client sees the changes of another one after a reload, or after its own next change.
- **One request at a time in the server.** That is enough for two clients on one machine.
- **The whole list is sent each time.** There are no pages and no way to delete a task.
