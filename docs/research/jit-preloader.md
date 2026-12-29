# 🔬 jit_preloader, read closely

[clio/jit_preloader](https://github.com/clio/jit_preloader), MIT, v8.0.0, read at commit `f7541cb`. As of 2026-12-29: 202 stars, last push 2025-07-21, 9 open issues and pull requests.

## How it works

| Step | Code | What happens |
|---|---|---|
| Tag | `active_record/relation.rb` `exec_queries` | every record of a result gets the same `jit_preloader`, which holds a strong array of all of them |
| Catch | `associations/*_association.rb` `load_target` | first read of an unloaded association calls `jit_preload(name)` |
| Batch | `preloader.rb` `jit_preload` | keeps the siblings that have the association and have not loaded it, hands them to `ActiveRecord::Associations::Preloader` |
| Chain | `preloader/ar7_association.rb` `run` | loaded children get a preloader of their own, so nesting works |
| Aggregates | `active_record/base.rb` `has_many_aggregate` | a method declared per association and per aggregate runs one `GROUP BY` |
| Filters | `active_record/base.rb` `preload_scoped_relation` | an explicit call that batches one filtered association |
| Signal | `n_plus_one_query` notification | fires on a load that was not batched |

The idea is right and small: **a record remembers who it was loaded with.** Everything here builds on it.

## What it leaves on the table

Every row is measured in [coverage-probe.md](coverage-probe.md) or readable in the source above.

| Gap | Detail |
|---|---|
| Off by default | `globally_enabled = true` is one more line someone has to know about |
| Only plain association reads | `.where`, `.count`, `.sum`, `.exists?`, `.any?`, `.size`, `.pluck`, `.order.first` still run once per row |
| Aggregates and filters need new code | `has_many_aggregate` and `preload_scoped_relation` help only the call sites someone rewrites |
| Raw key lookups | `Model.find_by(id: row.other_id)` in a loop is not seen |
| JOIN roots lose their children | records built by `eager_load`, or by `includes` that turned into a JOIN, are not tagged: 201 queries where Goldiloader needs 2 |
| **Wrong rows** | `has_many :top, -> { order(…).limit(3) }` is preloaded with one global `LIMIT 3`, so 20 owners share 3 rows |
| **Stale rows** | a sibling's association loaded early does not see a write made later in the same loop |
| Overfetch, rows | one owner read means all owners loaded; `has_one … order` loads every candidate row |
| Overfetch, declared | an unread `includes` still runs |
| Overfetch, columns | always `SELECT *`, so one `transcript.id` loads every transcript body |
| Memory | one live record keeps the whole result alive (its README says so) |
| Never learns | the hundredth run of a page makes the same choices as the first |

## Open reports worth keeping as test cases

| Upstream | Case |
|---|---|
| [#61](https://github.com/clio/jit_preloader/issues/61) | stack level too deep on `model.reload` |
| [#32](https://github.com/clio/jit_preloader/issues/32), [#31](https://github.com/clio/jit_preloader/pull/31) | associations loaded twice, duplicated results |
| [#76](https://github.com/clio/jit_preloader/pull/76) | aggregates with a custom primary key |
| [#56](https://github.com/clio/jit_preloader/pull/56) | `ORDER BY` left inside a grouped aggregate |
| [#81](https://github.com/clio/jit_preloader/pull/81), [#51](https://github.com/clio/jit_preloader/pull/51) | association scopes with joins |
| [#55](https://github.com/clio/jit_preloader/issues/55) | preloaded `nil` |
| [#22](https://github.com/clio/jit_preloader/issues/22) | N+1 tracking in production |

## What we take, what we change

| Take | Change |
|---|---|
| cohort tagging at `exec_queries` | weak references; JOIN children tagged too → [cohorts](../idea/03-cohorts.md) |
| Rails' own `Preloader` for plain associations | never for a scope with a limit; per-owner SQL instead → [batching](../idea/04-batching.md) |
| the notification | one report that names the line and the fix → [ai-agents](../idea/11-ai-agents.md) |
| `has_many_aggregate`, `preload_scoped_relation` | nothing to declare: plain `.count` and `.where` batch themselves |
| load everything on first touch | rent, then buy, then learn → [when to load](../idea/05-when-to-load.md) |

This is a clean redo, not a fork. No upstream code is copied; if any ever is, its MIT notice comes with it.
