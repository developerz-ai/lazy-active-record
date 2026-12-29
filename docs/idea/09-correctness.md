# ⚖️ Correctness

**An app must not be able to tell, except by counting queries.** Three existing gems fail that in the [probe](../research/coverage-probe.md): two give limited associations the wrong rows, all three show a stale row after a mid-loop write. This page is how we do not.

## The invariant

For every read: the value equals what plain Rails would return for the same call at the same moment, in a run where nothing else writes.

Allowed to differ: the number, order, text and timing of SQL statements, and the visible effect of *other* sessions' commits inside the window that `preload` already has today.

## Two rules for writes

| Read | Rule | Because plain Rails would have… |
|---|---|---|
| declared by the app (a [hint](06-eager-loading-as-hints.md)) | **flush before** the write | read it early |
| batched by us, still on the shelf | **drop after** the write | read it late |

A claimed record is the app's. We never touch it again.

## Epochs

Each table has a counter per connection. A write bumps it. A shelf remembers the counter it was filled at. On claim: equal → hand out; different → refetch. One integer comparison per read.

| Case | Treatment |
|---|---|
| `UPDATE` of one known row through a model, key columns unchanged | only that row on the shelf is dropped. The common loop "read, then `update!`" keeps its batch |
| any other write to a table | the table's epoch |
| triggers, `ON DELETE CASCADE`, writable views | read once from the catalog; a write bumps every table it can reach |
| raw SQL we cannot parse | bump **everything** |
| rollback, savepoint rollback | bump everything the transaction wrote |

Without the first row, a loop that writes each owner would refill the shelf every time and turn N+1 into N². The [circuit breaker](05-when-to-load.md#5-circuit-breaker) is the second line of defence.

## Handing out

- **By exact key.** A row goes only to the owner whose key matches, with the database's own equality. A wrong guess wastes rows and changes nothing.
- **Fresh objects.** `author.books.where(…)` twice gives two sets of objects in Rails. So here too: the shelf builds new records per claim.
- **Same order.** Explicit order is kept. With no order, ties may already come back in any order from the database; we keep primary-key order inside a batch.
- **Same missing value:** `[]`, `nil`, `0`, `false`, as in the [batching table](04-batching.md#step-2-pick-a-plan).
- **Same errors, same place.** If a batch raises, forget it and run plain Rails for this owner. The app sees the error Rails would have raised, on the line that caused it.
- **Same inverse links.** `book.author` is the same object as the owner, as `inverse_of` promises.

## When in doubt, plain Rails

| Situation | |
|---|---|
| hook signature not recognised | that trick is off |
| relation carries a feature with no proven plan | run as written |
| record read from another thread or fiber | run as written |
| explicit `strict_loading` | still raises: the app asked for that |
| a tenant or authorisation condition in the relation | it is part of the template, so it is in the batch. The condition is never moved, merged or dropped |

The last row is a security rule. A batch must never widen a `WHERE`. Only the owner's key predicate is replaced, and only by keys of owners the app already holds.

## Known differences we accept

| Difference | Why it is fine |
|---|---|
| Under `READ COMMITTED`, siblings see one moment instead of N moments | the same window as `preload`, and more consistent |
| SQL text and query counts change | tests that assert exact SQL need care → [legacy apps](12-legacy-apps.md) |
| A slow batch delays the second owner instead of spreading over N | total work is lower; budgets cap it |

How all this is proven → [13-testing](13-testing.md).
