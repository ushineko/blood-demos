# Blood demo bench and tutorial

> **Note**: This work has no associated issue tracker ticket. Consider creating one for traceability.

## Context

Blood is a compiled language from Anomaly, the company behind OpenCode. Its repository was created on
2026-12-12, and it is early pre-alpha: upstream promises no backward compatibility before 1.0.

This repository is an experiment. It collects runnable lessons that show how the language, its bindings
and its tooling work. It also tests whether Blood can produce desktop programs that look and behave like
the ushineko tools, which are built on
[fynedesygn](https://github.com/ushineko/fynedesygn). The result may become the basis for further work or
for porting other tools.

If the result is accepted, it is published as `ushineko/blood-demos` on GitHub.

### Findings that this spec relies on

Tested on 2026-12-31 with Blood 0.0.29 on CachyOS x86-64 with Clang 23.1.7. The first three rows were found with
0.0.28; the primitives were rendered again with 0.0.29.

| Finding | Evidence |
|---|---|
| `blood new`, `check`, `test`, `lint`, `build` and `run` work | Generated `hello` project, all exit 0 |
| `ui` primitives accept the fynedesygn colours, radius, padding and text size | Offscreen render of a Breeze Dark shell at 1180 x 760; window, button, selection, negative and separator colours match exactly |
| `ui.kit` widgets cannot carry the nine schemes | They take `ui.tokens.Theme`, an enum of `Dark` and `Light` |
| `ui` fetched as a package can use `wgpu-native` from the home directory | 0.0.28 refused it. 0.0.29 accepts it when the Clang wrapper is in the same prefix, at `bin/wgpu-clang` |
| One program can use `ui` with other official packages | `spikes/live-window` uses `ui`, `sql` and `sql.sqlite` |
| A live window takes pointer input on Wayland | `scripts/test-live-window.sh`: clicks sent through Weston are stored in SQLite and switch the scheme |
| The live window works on the KDE desktop | The spike and the gallery, run by the operator on 2026-12-31 |
| Keyboard input and hover work in a live window | `lessons/11-gui/check.sh`: hover colour, Ctrl+R and clicks sent through Weston |

## Requirements

### Scope

Each lesson is a directory with a short `README.md` and code that runs. A lesson states what it shows, the
commands to run, the expected output and any upstream limitation that affects it.

| Lesson | Content |
|---|---|
| `01-language` | Syntax, structs, enums, `match`, typed failures, ownership modes, closures, derives |
| `02-effects` | `needs` and `provide`, capabilities, replacing a service in a test |
| `03-concurrency` | Scopes, `race`, timeouts, deterministic scheduling in tests |
| `04-testing` | Unit tests, property tests with shrinking and replay, model checking with `verify` |
| `05-bindings` | Systems programming with foreign compiled code: Blood calling a C library and an installed system library, C calling Blood, WebAssembly called from Node, and running another compiled program |
| `06-crypto-tls` | See [Crypto and TLS](#crypto-and-tls) |
| `07-tooling` | `check`, `lint`, `test`, `bench`, `profile`, `map`, `show`, `pkg`, `lsp` |
| `08-standard-library` | Strings, lists, maps, sets, sorting, JSON, time, files |
| `09-rest-services` | Two small REST services, where one calls the other: routing, JSON, errors, timeouts, health |
| `10-web-ui` | A browser frontend for the services of lesson 09 |
| `11-gui` | See [GUI](#gui) |
| `12-capstone` | A small tracker: JSON over HTTP, SQLite storage, a GUI client and a `tui` client |

A runbook, `docs/runbook-linux.md`, covers setting up a Linux machine from nothing to a passing `scripts/check.sh`,
with verification, common failures, upgrading and removal.

The operator added lessons 08 to 10, the wider scope of lesson 05 and the runbook on 2026-12-31, after phase 2. The GUI
and capstone lessons moved from 08 and 09 to 11 and 12.

### Crypto and TLS

The lesson covers HMAC, Argon2 password hashing, Ed25519 signatures, AES-GCM and a TLS 1.3 connection over
loopback. It uses throwaway keys generated at run time. Each operation runs against both backends, because
they implement the same `crypto.Crypto` and `tls.Tls` services.

| Backend | Risk to state |
|---|---|
| `crypto.awslc`, `tls.awslc` | AWS-LC and Argon2 are maintained separately. The Blood bindings and C shims are new and unaudited. |
| `crypto.Unaudited`, `tls.Unaudited` | The implementation itself is unaudited. Upstream limits it to tests and experiments. |

The risk is stated at the top of the lesson and in the root README, with the options for a production system:
commission an audit of the code in use, or terminate TLS in front of Blood with software such as Caddy or
nginx. The notice is information. The demos do not block, prompt or require an override flag.

### GUI

A Blood package named `desygn` applies the fynedesygn rules. The source of record is `docs/design-system.md`
and `theme/` in fynedesygn 0.1.130 (`adf31c2`).

- **Theme**: all nine palettes with their radius and padding, base text size 12, and the heading, subheading
  and caption ratios (1.3, 1.15, 0.85).
- **Shell**: header, section navigation at 0.16 of the width, one content scroller, status bar, and a default
  window of 1180 x 760.
- **Widgets**: heading, dim text, separator, button (normal, primary, danger, disabled), fact row, status
  text, swatch, text field, banner and busy popup.
- **Status**: `info`, `good`, `warn` and `bad`, coloured from the active palette.
- **Gallery**: a program that shows every widget in every scheme and switches scheme while it runs.

The two binding rules are requirements: nothing temporary moves the interface, and each section has one
scroller.

Out of scope for this spec: glance windows, wizards, Markdown and Mermaid rendering, font pickers, persisted
settings, and porting an existing tool.

### Repository layout

```mermaid
flowchart TD
    setup["scripts/setup.sh"] -->|"checks tools, writes wgpu-clang"| wgpu["~/.local/wgpu-native"]
    setup -->|"fetches what package.lock pins"| cache["~/.cache/blood"]
    cache --> ws["one workspace: lessons, desygn, capstone, spikes"]
    wgpu --> ws
    check["scripts/check.sh"] -->|"check, lint, test, build, live test"| ws
```

- `scripts/setup.sh` checks the prerequisites, writes the Clang wrapper into the `wgpu-native` directory and
  fetches the pinned packages. It reports a missing tool and never installs one.
- `scripts/env.sh` sets `PATH` and `BLOOD_CC` for the current shell. No shell startup file is edited.
- `scripts/check.sh` runs every lesson's checks and exits non-zero if any fail. `--no-gui` skips the GUI part.
- `scripts/test-readme.sh` runs the commands in a README and compares the output with the text.
- `scripts/test-runbook.sh` follows the Linux runbook in a clean container.
- `scripts/refused.sh` checks that the compiler refuses the programs in a lesson's `refused/` directory.
- The compiler version is pinned to 0.0.30 in `workspace.blood`, and packages are pinned in `package.lock`.

### Order of work

Work stops for review after each phase.

1. Scripts, root README, and a spike for the two unproven points: a live window, and one program that uses
   `ui` together with other packages.
2. Lessons 01 to 04 and 07.
3. Lessons 05 and 06, and the Linux runbook.
4. Lessons 08, 09 and 10.
5. `desygn` and the gallery.
6. Capstone.

## Acceptance Criteria

### Repository

- [x] AC1: On a machine with the documented prerequisites, `scripts/setup.sh` followed by `scripts/check.sh`
      exits 0 from a fresh clone.
- [x] AC2: `scripts/check.sh` exits non-zero and names the lesson when any lesson fails, shown by breaking one
      on purpose.
- [x] AC3: `scripts/setup.sh` stops with a message when the Blood or `wgpu-native` version differs from the
      pinned one.
- [x] AC4: Every lesson has a README whose commands were run and whose expected output was copied from a real
      run.
- [x] AC5: `blood check`, `blood lint` and `blood test` pass for every package written in this repository.

### Language, tests and tooling

- [x] AC6: Lesson 04 includes a property test that fails on purpose, shrinks its input and prints a replay
      token. `check.sh` asserts the failure instead of ignoring it.
- [x] AC7: Lesson 04 includes a `verify` model whose property holds, and a broken variant that reports a
      counterexample.
- [x] AC8: Lesson 07 shows real output from `bench` and `profile`, and a script that gets a diagnostic from
      `blood lsp` over stdin and stdout.

### Bindings, crypto and TLS

- [x] AC9: A Blood program calls a compiled C library and receives a callback from it.
- [x] AC10: A C program links a Blood static library, calls it, and reads a trap code from a failed call.
- [x] AC11: Node loads a Blood WebAssembly module and checks a returned value.
- [x] AC24: A Blood program calls a function in a library that the Linux distribution installed.
- [x] AC25: A Blood program runs another compiled program, sends it input, and handles its output and its exit code.
- [x] AC12: HMAC, Argon2, Ed25519 and AES-GCM match published test vectors on both backends, with no mock.
      Where a backend does not support an operation, the lesson records it.
- [x] AC13: A TLS 1.3 client and server exchange data over a loopback socket, and the client rejects a
      certificate it does not trust.
- [x] AC14: The lesson README and the root README state the audit status of each backend and the options for
      production use. No crypto or TLS demo refuses to run or asks for confirmation.
- [x] AC15: No private key, password or token is committed.

### GUI

- [x] AC16: The nine palettes equal the values in fynedesygn `adf31c2`. A script compares them with the Go
      source.
- [x] AC17: The gallery renders offscreen in all nine schemes, and a pixel check finds the exact window,
      button and selection colours in each image.
- [x] AC18: In a live window on KDE Wayland, clicking a navigation row changes the section, and the scheme
      switcher changes the colours without a restart.
- [x] AC19: Showing and hiding a banner or the busy popup leaves the position of every other widget unchanged.
      A test compares the rectangles.
- [x] AC20: Each gallery section contains exactly one scroller. A test counts them.
- [x] AC21: The gallery and the fynedesygn gallery are compared side by side in Breeze Dark, and the
      differences are listed in the lesson README.

### Standard library, services and web

- [x] AC26: Lesson 08 has a runnable example and a test for each of: strings, lists, maps, sets, sorting, JSON, time and
      files.
- [x] AC27: Two REST services run as separate processes on loopback. `curl` creates and reads a record, and one service
      gets data from the other over HTTP.
- [x] AC28: When the second service is stopped or slow, the first one answers with a defined error within its timeout.
- [x] AC29: A real browser loads the web frontend, creates a record through the REST service and shows it.

### Runbook

- [x] AC30: `docs/runbook-linux.md` takes a Linux machine from nothing to a passing `scripts/check.sh`. Each command was
      run, and distributions that were not tested are marked.

### Capstone

- [x] AC22: The server stores a record through HTTP in a real SQLite file. The record is still there after a
      restart.
- [x] AC23: The GUI client and the `tui` client each create a record through the running server and show it.

## Test Strategy

Approved with the spec on 2026-12-31.

| Level | Used for | Contract |
|---|---|---|
| Unit, in memory | Lessons 01 to 04 and 08, palette and layout logic | What the function or widget does for its caller |
| Headless UI | Banner stability, one scroller, navigation state | The two binding rules |
| Integration, real systems | C, a system library, Node, AWS-LC, loopback TLS, SQLite file, HTTP between processes, a browser | The boundary works, with no mock |
| Pixel | Scheme colours only | The palette reaches the screen |

In-memory services appear only where they are the subject of the lesson, as in `02-effects`. Whole-image
comparison is avoided because text rendering differs between machines.

## Risks & Assumptions

- **Upstream change**: 0.0.27, 0.0.28 and 0.0.29 were released within two days, and 0.0.29 lists many breaking
  changes. The version is pinned, and upgrading is a separate decision. Phases 1 to 5 used 0.0.29. Phase 6 moved
  to 0.0.30, which fixes four advisories for 0.0.29. No lesson code had to change.
- **Memory safety**: upstream states that the ownership checker "still accepts some unsafe programs". The root
  README repeats this.
- **Crypto and TLS**: unaudited, as described above. Accepted for demos and stated as a production risk.
- **Native code**: `ui`, `crypto.awslc` and `tls.awslc` run C code with the user's privileges. Each use is
  declared with `allow_ffi: true` and explained.
- **Icons**: icons on Linux are untested, and fynedesygn uses Fyne's icon set. The first version may use text
  labels only.
- **Platform**: Linux x86-64 only. macOS and Windows are untested.
- **Rollback**: all work is in this repository. Removing `~/.blood`, `~/.cache/blood` and
  `~/.local/wgpu-native` removes everything installed outside it.

## E2E Test Plan

Environment: the development machine, from a fresh clone in an empty directory. There is no deployed service.

| Step | Expected result | Covers |
|---|---|---|
| Clone, then run `scripts/setup.sh` and `scripts/check.sh` | Exit 0, one line for each lesson | AC1, AC3 to AC17, AC19, AC20, AC22, AC24 to AC29 |
| Follow `docs/runbook-linux.md` | `scripts/check.sh` exits 0 | AC30 |
| Break one lesson and run `scripts/check.sh` | Non-zero exit that names the lesson | AC2 |
| Open the gallery, use the navigation and switch schemes | Section and colours change | AC18 |
| Compare both galleries in Breeze Dark | Differences recorded | AC21 |
| Start the server and create one record from each client | Both records appear in both clients | AC23 |

Results, 2026-12-31:

| Step | Result |
|---|---|
| Fresh clone, `setup.sh` and `check.sh` | Passed in clean containers: Debian 13 with 112 steps, Ubuntu 26.04 with 111 steps and without the browser test |
| Follow the runbook | Passed in the same two runs |
| Break one lesson | Each phase introduced faults on purpose, and `check.sh` named the lesson |
| Gallery on the desktop | The operator ran it on KDE Wayland and accepted it |
| Compare both galleries | Differences are in the README of lesson 11 |
| One record from each client | `lessons/12-capstone/check.sh`: both tasks are in the SQLite file and in both clients |

### Prod visibility

Not applicable: this is a demo repository with no production deployment. Agreed by the operator on 2026-12-31.

## Alternatives Considered

- Considered `ui.kit` for the widgets; rejected because its theme is a fixed `Dark` or `Light`.
- Considered `wgpu-native` in `/usr/local`, which Blood's `ui` searches by default; rejected because it needs root
  and writes to the system.
- Considered a local copy of the `ui` source, which 0.0.28 needed; dropped because 0.0.29 accepts the fetched
  package.
- Considered GTK through the C bindings; rejected because the binding layer would have to be written first.

## Publishing

Publishing happens after review, as a separate approved step: create `ushineko/blood-demos`, then push. The
repository uses the MIT licence, like fynedesygn, and the branch is named `main`.

## Executive Summary

The repository holds twelve runnable lessons on Blood, a package that applies the fynedesygn design system, and scripts that
check all of it. Blood can build desktop programs that look like the ushineko tools, with the differences listed in lesson 11.
Reviewers should start with `lessons/12-capstone`, which uses most of the other lessons, and with the risks in the root README.

## Status: COMPLETE
