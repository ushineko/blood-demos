# 01: Language

A small stock list that shows how Blood code is put together. Start with [`main.blood`](main.blood), which is
one file read from top to bottom, and then [`main_tests.blood`](main_tests.blood).

Run the commands from the repository root, after `source scripts/env.sh`.

```console
$ blood run language.main
cable: ok
mouse: only 3 left
webcam: order now
took 10 cables, 2 left
mouse: wanted 9, but there are 3
mouse and keyboard: not both
items in stock: 4
```

## What to look for

| Idea | Where | Point |
|---|---|---|
| Structs and defaults | `Item` | `reorder_at` has a default, so most items leave it out |
| Enums and `match` | `Level`, `advice` | A case can carry data, and `match` has to cover every case |
| Methods | `Item.level` | A plain function whose name starts with the type |
| Typed failures | `take` | `fails { StockError }` is part of the signature |
| Handling a failure | `main` | `?` passes it on, `??` gives a default, and `catch` looks inside |
| Ownership | `add` | `mut` lends for writing and `move` gives away, both written at the call too |
| Closures | `total` | Passed straight into the call that uses them |

Two things differ from Rust. `let` is mutable without a keyword, and there are no lifetime annotations.

## What the compiler refuses

The programs in [`refused/`](refused) are wrong on purpose. `scripts/refused.sh` compiles each one in a temporary
copy of the lesson and checks the reason:

```console
$ scripts/refused.sh lessons/01-language
refused  ignored-failure: unhandled_failure
refused  missing-case: non_exhaustive_match
refused  use-after-move: use_after_move
```

Add a name to see the whole message. It points at the use and at the move that caused it:

```console
$ scripts/refused.sh lessons/01-language use-after-move
[access] rejected use_after_move: use of moved value `cable` (moved at expr 9) — `.clone()` `cable` before moving it (language:language.twice) at lesson/refused.blood:8:5 (expr 10)
 --> lesson/refused.blood:8:5
  |
8 |     cable.count
 at lesson/refused.blood:7:25 (expr 9): `cable` moved here
 --> lesson/refused.blood:7:25
  |
7 |     add(mut items, move cable)
error: 1 definition(s) refused
```

## Limits

Upstream says that the ownership checker "still accepts some unsafe programs" in this version. A program that
compiles is therefore not proven to be memory safe.
