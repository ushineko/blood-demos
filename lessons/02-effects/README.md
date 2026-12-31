# 02: Effects

A Blood function lists the outside services it uses, such as the clock or the file system. The caller chooses what
stands behind each one. This lesson keeps a journal in a file, and tests it without touching the disk.

Run the commands from the repository root, after `source scripts/env.sh`.

```console
$ rm -f build/journal.txt
$ blood run effects.main -- build/journal.txt
entries in build/journal.txt: 1
$ blood run effects.main -- build/journal.txt
entries in build/journal.txt: 2
$ blood run effects.main -- no-such-directory/journal.txt
cannot use no-such-directory/journal.txt
```

```mermaid
flowchart LR
    log["log() needs Journal, Clock"] --> journal["service Journal"]
    log --> clock["service Clock"]
    journal -->|"main"| file["FileJournal: a real file"]
    journal -->|"test"| memory["FileJournal on MemFs"]
    journal -->|"test"| locked["LockedJournal: every write fails"]
    clock -->|"main"| real["the system clock"]
    clock -->|"test"| fixed["Clock.Test: moved by hand"]
```

## What to look for

- **`needs` in a signature.** `log` cannot read the clock or write to the journal without saying so. Its callers
  have to say so too, up to the place that provides the service.
- **`provide` in `main`.** This is the only place that names the real file system.
- **Layers in tests.** `main_tests.blood` runs the real `FileJournal` on a file system in memory, and moves the
  clock by 90 seconds without waiting. `LockedJournal` shows what happens when a write is refused.
- **`caps` in `package.blood`.** This is the limit for the whole package, and it has no `.Net`.

## What the compiler refuses

```console
$ scripts/refused.sh lessons/02-effects
refused  hidden-clock: service_wiring
refused  network: package does not declare capability `.Net`
```

`network` opens a socket and declares that honestly with `needs`. The package limit still stops it:

```console
$ scripts/refused.sh lessons/02-effects network
[check] rejected service_wiring: cannot provide `std.sys.Net`: package does not declare capability `.Net` (effects.phone_home.main) at lesson/refused.blood:5:5 (expr 0)
 --> lesson/refused.blood:5:5
  |
5 |     let l = try std.sys.Net.listen(std.sys.SocketAddr.localhost(0), std.sys.ListenOptions {})
6 |     match move l { .Ok(fd) => std.sys.Net.close_quiet(move fd), .Err(_) => {} }
7 |     0
  hint: add the missing capability to `caps: [...]` in `package.blood`, or provide only the needed layers
error: 1 definition(s) refused
```

## Limits

The compiler enforces `caps`; the operating system does not. C code called through `allow_ffi` is outside the check,
and upstream fixed several ways around `caps` in the releases before 0.0.29. Untrusted code still needs a sandbox.
