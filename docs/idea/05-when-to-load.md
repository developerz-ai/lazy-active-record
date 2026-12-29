# 🎯 When to load, and how much

Batching at first touch is a bet that every sibling will be read. When the bet is wrong the app loads 1,000 rows to show one. This page is the algorithm that replaces the bet.

## 1. Rent, then buy

The ski-rental problem: rent until you know you will ski often, then buy.

| Touch | Do |
|---|---|
| First owner asks | **rent**: plain Rails, that owner only |
| Second *different* owner asks the same template | **buy**: batch the remaining owners |

- Worst case it costs **one** extra query compared with batching at once.
- `authors.first.books` loads one author's books. All three existing gems load everyone's.
- `show` pages, `.find { … }` and `break` after the first match cost what plain Rails costs.

## 2. Slow start for heavy data

"Buy everything" is wrong when each owner brings megabytes. Then the batch grows as TCP and disk read-ahead do: 1, 4, 16, 64, … owners.

| Owners read | Queries | Owners loaded for nothing |
|---:|---:|---|
| 1 | 1 | none |
| 21 | 3 | none |
| 341 | 5 | none |
| stop anywhere | ≤ log₄ n + 2 | always fewer than 4× what was read |

A byte budget (start at 16 MB per batch) caps every step. This is what the file-archive job in [legacy-evidence](../research/legacy-evidence.md#what-people-had-to-work-around) needed.

## 3. The cost rule

With history, stop guessing and compare. For `k` unread owners:

```
alone  = p · k · (q + r·c)          q  fixed cost of one round trip
batch  =     q + k · r·c            r  rows per owner
                                    c  cost per row
batch wins when                     p  share of owners that get read

        p  >  (q/k + r·c) / (q + r·c)
```

Example inputs, **not measurements**: `q` = 500 µs, `c` = 10 µs, `k` = 50.

| Rows per owner | Batch when at least this share is read |
|---:|---:|
| 1 | 4 % |
| 10 | 18 % |
| 100 | 67 % |
| 1,000 | 95 % |

Two lessons. For small associations a batch is right even if most of it is wasted. For large ones "load all" is only right when nearly all are read. No fixed policy covers both.

`q`, `r` and `c` are measured live from the app's own queries, so a database 5 ms away and one on localhost get different answers.

## 4. Learning

**Key:** call site + template. The call site is a hash of the first few *application* frames, not one line: the same helper called from `index` and from `show` behaves differently. AutoFetch and Ebean both landed on the call stack for this reason.

**Record**, when a cohort dies or the request ends:

| Counter | Used for |
|---|---|
| owners available, owners read | `p` |
| rows and bytes per owner | `r`, byte budget |
| columns read | [column pruning](07-overfetch.md) |
| which template came next | fusing, [step 4 of batching](04-batching.md#step-4-fuse-what-is-known-to-follow) |

**Decide** with the pessimistic end of a confidence interval (Wilson lower bound), so two lucky runs do not count as proof. Few samples: rent, then buy. Strong history: act on first touch.

| State | First touch does |
|---|---|
| cold | rent, then buy |
| warm, `p` above the cost rule | buy at once |
| warm, `p` below it | keep renting |
| warm and always followed by X | fuse X |

**Forget.** Counters decay, so a deploy that changes a view is relearned within some dozens of requests. A profile that starts missing drops back to cold at once.

**Store** in process memory: a bounded LRU, a few hundred bytes per site. Copy-on-write shares it with forked workers. No file and no Redis by default.

> A profile changes **when and how much** is loaded. It can never change a result. A poisoned profile costs milliseconds, not correctness.

## 5. Circuit breaker

A batch that keeps getting thrown away is worse than an N+1. If writes invalidate a template's shelf twice in one cohort, stop batching it for that cohort. If a site wastes more than it saves over a window, pin it to plain Rails and report it.
