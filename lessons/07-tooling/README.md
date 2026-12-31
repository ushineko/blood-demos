# 07: Tooling

The `blood` command holds the compiler, test runner, linter, profiler, package manager and language server. This
lesson uses them on a word counter that has a fast version and a wasteful one.

Run the commands from the repository root, after `source scripts/env.sh`.

## Everyday commands

```console
$ blood check lessons/07-tooling
ok: check
$ blood lint lessons/07-tooling
ok: 0 lint findings
$ blood run tooling.main
different words: 50, slow version: 50
```

`check` finds type, effect and ownership errors. `lint` finds code that compiles and could be better. It exits 0 when
it only has advice, so `scripts/check.sh` reads its summary as well.

## Finding your way around

`map` lists what a file or package defines, and `show` prints a definition or its callers. Both work on the standard
library too.

```console
$ blood map --sig lessons/07-tooling/main.blood
lessons/07-tooling/main.blood:
  pub fn tooling.bench_count(mut b: std.perf.Bencher) -> u64
  pub fn tooling.bench_count_slow(mut b: std.perf.Bencher) -> u64
  pub fn tooling.count(text: str) -> Map<str, u64>
  pub fn tooling.count_slow(text: str) -> Map<str, u64>
  pub fn tooling.main() needs { std.sys.Stdio } fails { std.sys.IoError }
  pub fn tooling.sample(words: u64) -> str
$ blood show --callers tooling.count
callers of tooling.count (4 direct):
  tooling.bench_count  lessons/07-tooling/main.blood:33
  tooling.main  lessons/07-tooling/main.blood:47
  tooling.words are counted, and extra spaces are not  lessons/07-tooling/main_tests.blood:3
  tooling.both versions agree  lessons/07-tooling/main_tests.blood:8
$ blood show --sig --docs std.text.split_views
pub fn std.text.split_views(s: str, move sep: str) -> Vec<view str>
`s` at each `sep`, as zero-copy `view str` slices: [[std.text.split]] is the owned
form. The vector's spine grows with the parts; no part copies a byte, so the caller keeps
`s` alive as long as it reads them. `sep` is given up rather than lent: a returned holder
borrows every non-`move` parameter, so a lent separator would make
`line.split_views(",")` refuse a literal that dies with the call (`split` keeps its own).
```

`blood guide` prints the manual by topic, for example `blood guide ownership`. `blood pkg search` looks through
Blood's own packages without a network connection:

```console
$ blood pkg search sqlite
bsqlite  [Clock, Fs, Random, Stdio]  reads and writes SQLite 3 files (plus C/Wasm)  (blood pkg add bsqlite)
bsqlite.cabi (workspace-only)  [Clock, Fs, Random, Stdio, ffi]  reads and writes SQLite 3 files (plus C/Wasm)
sql.sqlite  [Clock, Fs, Random, Stdio]  one interface for SQL databases, on `bsqlite` or `pg`  (blood pkg add sql.sqlite)
```

## Measuring

`bench` runs every public function whose name starts with `bench_`. The numbers in this section come from one
machine and change from run to run:

```sh
blood bench lessons/07-tooling
```

```text
name                      median ns/iter  p95 ns/iter  peak RSS
---------------------------------------------------------------
tooling.bench_count               8629.4       8705.9   2.4 MiB
tooling.bench_count_slow          107254       109129   2.4 MiB
```

`profile` then shows why. With `--alloc` it names the line that allocates the most, which is the `seen.clone()` in
`count_slow`. The output below is shortened:

```sh
blood profile tooling.main --alloc
```

```text
ALLOC: allocs 100.4K  bytes 67.1MiB (701.1 B/alloc)  buf-copies 100.0K  runtime-sites=15  static-relocs=15
RUNTIME ALLOC SITES (15):
  29.4MiB  19999x  elem=24B  clone<Buf_Str> (lessons/07-tooling/main.blood:20)  <- tooling.count_slow
  14.9MiB  39998x  elem=4B  clone<Buf_u32> (lessons/07-tooling/main.blood:20)  <- tooling.count_slow
```

`blood profile tooling.main --lines` samples where the time goes. On Linux it needs `perf`.

## In an editor

`blood lsp` speaks the Language Server Protocol, so an editor that supports it can show errors while typing.
[`lsp.sh`](lsp.sh) plays the part of the editor. It opens `main.blood` with a mistake that was never saved, and prints
the answer:

```console
$ lessons/07-tooling/lsp.sh
"message":"rejected type_mismatch: expected `str`, found `u64`"
```

## Limits

- All members of a workspace load together. A syntax error in one lesson makes `lint` fail in all of them, and can also
  stop `check` and `test`. The message names the file that has to be fixed.
- `profile` prints the full path of the source file, including the home directory. Shorten it before sharing.
