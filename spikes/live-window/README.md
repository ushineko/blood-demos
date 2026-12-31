# Live window

A native window that writes each click to a SQLite file. It answers two questions from
[spec 001](../../specs/001-blood-demo-bench.md): whether a window built with Blood takes input, and whether one
program can use `ui` together with other packages. Both answers are yes.

From the repository root:

```sh
source scripts/env.sh
mkdir -p build
blood build live_window.main -o build/live-window
build/live-window
```

"Record a click" adds a row to `clicks.db` in the current directory, and the count is still there the next time
the program starts. "Switch scheme" changes the colours in place.

`scripts/test-live-window.sh` does the same without a person. It runs the program in Weston inside Xvfb, clicks
the buttons, and reads the database with `sqlite3`:

```text
live window: 2 clicks stored in SQLite, scheme switched from dark to light
```

## What it shows

- **`provide` at the edge.** `main` supplies the window, the file system and the database. The tests supply an
  in-memory database to the same `on` function.
- **Failure as a value.** `on` turns a failed write into a message in the window. The second test covers it by
  leaving out the table.
- **Colours from the program.** The window uses `ui.Style` directly. The ready-made `ui.kit` widgets accept only
  a fixed `Dark` or `Light` theme.

## Limits

Only pointer input through Weston is tested. Keyboard input and hover are not.
