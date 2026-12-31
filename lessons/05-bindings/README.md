# 05: Bindings and systems programming

How Blood works with code that something else compiled. There are four directions, from the closest connection to the
loosest.

| Directory | Direction | Mechanism |
|---|---|---|
| [`blood-calls-c`](blood-calls-c) | Blood calls C, and C calls back | C source compiled into the program |
| [`system-library`](system-library) | Blood calls zlib | A library that the distribution installed |
| [`blood-library`](blood-library) | C and JavaScript call Blood | A static library, and a WebAssembly module |
| [`other-program`](other-program) | Blood runs `sort`, `grep` and `sleep` | A separate process with pipes |

Run the commands from the repository root, after `source scripts/env.sh`.

## Blood calls C

`readings.c` is an ordinary C file that knows nothing about Blood. It fills a struct, reports an error through `errno`
and calls a function that it was given.

```console
$ blood run blood_calls_c.main
low 19, high 41, mean 27.6
2 readings above 30, the last at index 4
empty list: C refused it, errno 22
```

- **`extern service`** declares the C functions. A slice becomes a pointer and a length, and `mut` becomes a pointer
  that C may write through.
- **`fails { std.os.Errno }`** turns a negative result into a typed failure.
- **`@repr(C)`** gives a struct the same layout as in C.
- **A callback cannot capture variables.** Its state travels through the context pointer, as in C.
- **`ffi.symbols`** in `package.blood` lists the C functions the package may call.

The rest of the program calls `summary` and `alarms`, two plain Blood functions that hide the C interface.

## Blood calls an installed library

This is the usual way to bring in a compiled library: no source, only its name (`libs: ["z"]`) and the declarations
copied from its header.

```console
$ blood run system_library.main
1600 bytes became 38, and came back equal
crc32 of 123456789: 3421780262
```

The compiler cannot compare those declarations with `zlib.h`. A wrong type is undefined behaviour, as it is in C, so
the tests compare the results with values that zlib's own documentation or a standard gives.

## C and JavaScript call Blood

`words.blood` marks three functions with `@export`. The same file is built twice, and [`check.sh`](check.sh) runs both
hosts:

```console
$ lessons/05-bindings/check.sh
from C:
words: 5
longest: compiled (8)
average of nothing: 0, trap code set
reason: trap: division_by_zero in words:words.average_length at lessons/05-bindings/blood-library/words.blood:26
words on 4 threads: 12
from Node:
words: 5n
longest: compiled (8)
average of nothing: RuntimeError
```

| | C, static library | Node, WebAssembly |
|---|---|---|
| Text | Pointer and length | Copied into the module's memory first |
| `u64` | `uint64_t` | `BigInt`, printed as `5n` |
| A trap, such as a division by zero | The call returns 0, and `blood_last_trap_code()` is set | An exception, after which the instance cannot be used |
| Threads | Any number | One |

The caller brings the buffer for a text result. Memory that Blood allocates during a call is freed when the call ends.

## Blood runs another program

A separate process needs no declarations, and a crash in it cannot damage the Blood program.

```console
$ blood run other_program.main
sorted: 4, 30, 100
has blood: true
has cobol: false
sleep 30: stopped
no-such-program: No such file or directory
```

Arguments are passed as a list and never through a shell, so text from a user cannot turn into a command.

## Which one to choose

```mermaid
flowchart TD
    q1{"Is it a program or a library?"} -->|program| process["Run it: other-program"]
    q1 -->|library| q2{"Is it installed, or is there source?"}
    q2 -->|installed| system["libs: system-library"]
    q2 -->|source| source["c_sources: blood-calls-c"]
```

## Limits

- C code runs with the program's full privileges, and Blood's checks stop at the call. A memory error in C can corrupt
  the Blood side.
- C++ and Rust libraries need a C interface (`extern "C"`) first.
- Tested on Linux x86-64 only. The declarations for zlib assume that `unsigned long` has 64 bits.
