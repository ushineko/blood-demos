# 08: The standard library

The parts of `std` that most programs use. Each topic has its own file, with small functions and their tests. The names
here are a selection; `blood show std.Vec` and `blood map --sig 'std.*'` print the rest.

Run the commands from the repository root, after `source scripts/env.sh`.

```console
$ rm -f build/stdlib.txt
$ blood run stdlib.main
strings  the-left-hand, query is a=b
lists    [4, 16], latest [c, d]
maps     [(to, 2), (be, 2), (or, 1), (not, 1)], by length [(3, [one, two]), (5, [three])]
sets     [blue]
sorting  The Left Hand of Darkness, Ubik, Solaris
json     {"book":"Ubik","days":14,"note":null}
json     field `days`: expected u64, found Token.Number at 1:23 (byte 22)
time     due 2027-01-14
time     2 hours apart
files    lines in build/stdlib.txt: 1
```

| Topic | File | Types and functions |
|---|---|---|
| Strings | `strings.blood` | `split`, `trim`, `find`, `std.text.join`, `lower`, `char_count` |
| Lists | `lists.blood` | `Vec`: `map`, `filter`, `fold`, `get`. `std.VecDeque` for a queue |
| Maps | `maps.blood` | `Map`: `lookup`, `insert`, `push_entry`, `remove`, `shift_remove` |
| Sets | `sets.blood` | `Set`: `insert`, `intersection`, `difference`, `is_subset` |
| Sorting | `sorting.blood` | `sort`, `sort_by`, `sort_by_key`, `binary_search` |
| JSON | `json.blood` | `@derive(std.Json)`, `encode`, `decode`, `Bad.format_in` |
| Time | `time.blood` | `Date`, `Timestamp`, `Duration`, RFC 3339 |
| Files | `files.blood` | `std.sys.Fs`, `std.sys.write_text`, and `MemFs` for tests |

## What to look for

- **`xs[i]` and `xs.get(i)`.** An index outside the list stops the program. `get` reports `std.NotFound`, which the caller
  can handle. Use `get` for a position that came from outside.
- **Text is counted in bytes.** `"naïve".len()` is 6. A slice that cuts a character in half stops the program.
- **`remove` on a `Map` changes the order.** It moves the last key into the gap. `shift_remove` keeps the order and does
  more work. `std.OrderedMap` always keeps it.
- **Files are a service.** `add_line` runs on the real disk in `main`, and on a file system in memory in a test.

```console
$ blood test lessons/08-standard-library
ok listed=0 picked=20 executed=20 passed=20 failed=0 skipped=0 refused=0
```

## Limits

`add_line` reads the whole file and writes it back. Two programs that do this at the same time can lose a line, and a
crash during the write can damage the file. Lesson 12 stores its data in SQLite for that reason.
