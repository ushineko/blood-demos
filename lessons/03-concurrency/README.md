# 03: Concurrency

Tasks in Blood belong to a block, and the block does not end until all of its tasks have. This lesson races two
downloads, waits for both, gives up on a slow one, and spreads work over the processor's cores.

Run the commands from the repository root, after `source scripts/env.sh`.

```console
$ blood run concurrency.main
race: from Lisbon
all: from Oslo, from Lisbon
timeout: gave up
primes: 168
primes: 1229
primes: 9592
```

## What to look for

| Form | Result | The other tasks |
|---|---|---|
| `all { a, b }` | Both results, in written order | If one fails, the others are cancelled |
| `race { a, b }` | The first result | Cancelled and waited for |
| `with_timeout(d) { a }` | The result, or the failure `Timeout` | Cancelled and waited for |
| `std.tasks.par_map(items) { ... }` | One result for each item, in input order | None |

The downloads are simulated with `sleep`, so the lesson needs no network.

## Testing with time

The two tests tagged `vm` wait for up to nine hours each. Blood's virtual machine moves the clock forward by itself,
so they finish at once and in the same order every time:

```console
$ blood test lessons/03-concurrency --engine vm --tag vm
ok listed=0 picked=2 executed=2 passed=2 failed=0 skipped=0 refused=0
```

## Limits

- A plain `blood test` runs native code, where the deterministic layer runs tasks one after another. The first task
  in a `race` can then win even when it is slower. Tests about order need `--engine vm`.
- `par_map` uses all cores with `std.tasks.PoolTasks`, which `main` provides.
