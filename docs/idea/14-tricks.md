# 🃏 Every trick on one page

All on by default once they ship. *Evidence*: **shipped** = another project runs it; **spiked** = works in our [spike](../research/spike.md), on SQLite; **idea** = not tried.

## Finding siblings

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 1 | Tag records of one result as a cohort | plain N+1 | Goldiloader, jit_preloader | shipped |
| 2 | Tag children of a JOIN | N+1 below `eager_load` | Goldiloader, ar_lazy_preload | shipped |
| 3 | Weak references to peers | memory held by one record | Django 6.1 | shipped |
| 4 | Rolling cohort per call site | records found one by one | — | spiked |
| 5 | Key provenance | `find_by(id:)` and `where(fk:)` in loops | Prisma batches lookups by tick | spiked |
| 6 | Key domains | wrong guesses in 5 | — | spiked |

## Turning N into one

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 7 | Query template minus the owner's key | filtered reads | Prosopite's fingerprint, turned round | spiked |
| 8 | Grouped aggregates | `.count`, `.sum`, `.exists?`, `.any?`, `.size` | `has_many_aggregate`, undeclared here | spiked |
| 9 | Top N per owner, window function | `.first`, `.limit`, `has_one` with order | Rails main, opt-in there | spiked |
| 10 | Top N per owner, `LATERAL` | the same, with an index | Rails main, Prisma | idea |
| 11 | `UNION ALL` with an owner index | scopes that take the owner | — | spiked |
| 12 | Array bind, padded lists | statement cache misses | pg practice | idea |
| 13 | Owners' query as a subquery | huge `IN` lists | Hibernate `SUBSELECT` | shipped |
| 14 | Fuse aggregates; answer `any?` from the load that follows | two queries per row | — | idea |

## Choosing when

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 15 | Rent, then buy | siblings loaded for nothing | ski rental | spiked |
| 16 | Slow start, byte budget | memory spikes | TCP, disk read-ahead | idea |
| 17 | Live cost rule | one policy for small and large rows | — | idea |
| 18 | Profile per call stack | the cold extra query | AutoFetch, Ebean | spiked, per line |
| 19 | Confidence bound and decay | lucky streaks, stale habits | statistics | idea |
| 20 | Prefetch and run in parallel what always follows | waiting in line | AutoFetch, Haxl, Rails `load_async` | idea |
| 21 | Circuit breaker | batches that never pay off | — | idea |

## Loading less

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 22 | Eager loads as hints | dead `includes` | — | spiked |
| 23 | Keep the JOIN, drop its unread columns | eager loads needed only as a filter | — | idea |
| 24 | Shelf of raw rows | objects and callbacks nobody asked for | — | idea |
| 25 | Learned heavy-column pruning | wide rows | Ebean; `accessed_fields` | idea |
| 26 | Late column for the whole cohort | the N+1 that pruning creates | Django 6.1 | shipped |

## Counting less

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 27 | Several filtered counts in one scan (`FILTER`) | status tabs, dashboards | SQL | idea |
| 28 | Rank missing counter caches by reads, rows walked and writes | counters nobody knew they needed | Bullet, without the cost | idea |
| 29 | Pick the counter type; warn about hot parents | lock queues on a busy parent | counter_culture, slotted counters | idea |
| 30 | Exact counter ledger, used automatically once it exists | drift and locks | ledgers in accounting systems | spiked, on PostgreSQL |
| 31 | Name a foreign key without an index | slow everything | many linters | idea |
| 32 | Capped counts for "99+" and pagination | counting what nobody reads | common practice | idea |

## Staying right

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 33 | Table epochs | stale siblings | — | spiked |
| 34 | Row-level invalidation for model updates | N² in read-then-write loops | — | idea |
| 35 | Flush hints before writes | `includes` that meant "as of now" | Sloth | idea |
| 36 | Hand out by exact key, fresh objects | any wrong guess | — | spiked |
| 37 | Fall back to plain Rails per call | bugs in the gem | — | idea |
| 38 | Version guard per hook | Rails upgrades | — | idea |

## Helping people and agents

| # | Trick | Fixes | From | Evidence |
|---|---|---|---|---|
| 39 | Findings as instructions | what cannot be batched | Prosopite's fix suggestions | shipped |
| 40 | Ratchet file in CI | new unbatchable loops | — | idea |
| 41 | Growth check, 2 rows and 20 | N+1s hidden by small test data | — | idea |

## Looked at, not taken

| Trick | Why not |
|---|---|
| Lazy result proxies everywhere, as in Sloth | a query's error would surface far from its line, and `nil` checks and `Array#===` lie |
| Fibers to discover all N reads before running any, as in Dataloader | someone must own the loop. `each` belongs to the app, and side effects would interleave |
| Answer `.count` from a `counter_cache` column | the column can have drifted; Rails' `.count` cannot |
| Identity map | Rails removed its own; shared objects change behaviour |
| Turning Ruby blocks into SQL (`select { … }` → `WHERE`) | Ruby and SQL disagree on `NULL`, collation and types |
| Merging `update!` per row into one statement | callbacks and validations run per row |
| One huge JSON query for the whole tree, as in Prisma | needs the shape up front. Possible later from a warm profile |
