# 04: Testing

Three kinds of test, from one example to every possible order of events. The code under test is a run-length
encoder in [`main.blood`](main.blood).

Run the commands from the repository root, after `source scripts/env.sh`.

```console
$ blood run testing.main
3 x 97
1 x 98
4 bytes in 2 runs
$ blood test lessons/04-testing --skip-tag broken
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

| Kind | File | Checks |
|---|---|---|
| Example | `main_tests.blood` | One input and its expected output |
| Property | `main_tests.blood` | A rule that has to hold for 500 made-up inputs |
| Model | `counter_tests.blood` | A rule that has to hold after every possible order of steps |

## A property test that fails

`encode_broken` drops bytes from a run that is longer than 3. Its test is tagged `broken` and fails on purpose:

```sh
blood test lessons/04-testing -k 'broken encoder'
```

The output below is shortened. Blood found a failing input, and then cut it down while it still failed. The last
line runs exactly that input again:

```text
testing.the broken encoder loses bytes (depth 0, Direct) vm
  fail cases=1 seed=0: assertion_failed
  original: bt1_38_testing.the broken encoder loses bytes_0_23_0_1_0_1_0_1_0_1_0_1_0_1_1_1_1_1_z3_1_1_z2
  shrink: 92/192 probes
  reduced: bt1_38_testing.the broken encoder loses bytes_0_4_1_1_1_1
  rerun: blood test --replay 'bt1_38_testing.the broken encoder loses bytes_0_4_1_1_1_1' --engine vm
```

The reduced input is four equal bytes, which is the shortest input that shows the bug. Blood remembers it, so a
second run starts from there and prints no `shrink` line.

## A model that finds a lost update

Two workers add 1 to a shared number by reading it and then writing it back. `verify` tries every order of those
steps. With a lock, the number is always 2 at the end. Without one, it finds this order:

```mermaid
sequenceDiagram
    participant A as Worker A
    participant N as Number
    participant B as Worker B
    A->>N: read 0
    B->>N: read 0
    A->>N: write 1
    B->>N: write 1
    Note over N: 1, and 2 was expected
```

## Checking that the failures happen

[`check.sh`](check.sh) runs both broken tests, and fails if either of them passes. It also replays the token:

```console
$ lessons/04-testing/check.sh
both failures were found, and bt1_38_testing.the broken encoder loses bytes_0_4_1_1_1_1 replays one
```

## Limits

A property test is evidence, because it samples inputs. The model result is a proof about the model, which is a
description of the program and not the program itself.
