# 🏚️ What real Rails apps look like

Six production Rails 8.1 apps we maintain, from about 120 to 6,000 Ruby files, all with jit_preloader on globally. Read-only survey, 2026-12-29. Apps are not named and examples are generalised.

## Shapes in the code

Text matches in `app/`, `lib/` and `engines/`, summed over the six apps. Upper bounds: not every match runs in a loop.

| Shape | Matches | Batched by jit_preloader |
|---|---:|:-:|
| `.includes` / `.preload` / `.eager_load` | 557 | runs them as written, read or not |
| `Model.find_by(…)` | 530 | — |
| `record.things.any?` | 321 | — |
| `record.things.where(…)` | 251 | — |
| `record.things.count` | 126 | — |
| `record.things.exists?` | 61 | — |
| `record.things.pluck(…)` | 32 | — |
| `record.things.order(…).first` / `.last` / `.limit` | 29 | — |
| `record.things.sum` / `.maximum` / … | 29 | — |

- **Counters:** 14 declared `counter_cache`s against 126 `.count` and 229 `.size` calls on associations. 15 counts are used only as yes or no (`count > 0`, `count.zero?`).
- 553 of the 557 eager loads are in two apps. The other four have at most 3 each: they banned eager loading and trust the preloader.
- Large columns are everywhere: the four apps with a `schema.rb` have 71 `jsonb` and 107 `text` columns in 141 tables.

## What people had to work around

| # | Incident | Trick that answers it |
|---|---|---|
| 1 | A list page asked "is there a transcript?" for each row. The preloader loaded every transcript body on the page: a 249 ms average query. Fixed by hand with an id-only query, pinned by a test | [columns](../idea/07-overfetch.md), batched `exists?` |
| 2 | A job walks an archive of files, one payload at a time. The first read loaded **every** payload into memory. The code now goes around the association on purpose | [rent, then buy](../idea/05-when-to-load.md) with a byte budget |
| 3 | A batch re-parents threaded comments. The first `parent` read loaded all parents, so replies validated against the parent *as it was before the move* and raised `RecordInvalid`. The loop had to be split by depth | [write epochs](../idea/09-correctness.md) |
| 4 | `items.kept.where(…)` in a display method ran once per row. Rewritten to filter in Ruby | [batched filters](../idea/04-batching.md) |
| 5 | `joins` and `includes` with the same hash turned the query into a JOIN. Its children were no longer tagged and an N+1 came back downstream. A test now asserts `eager_loading?` is false | [JOIN children tagged](../idea/03-cohorts.md) |
| 6 | A page of 50 rows ran 50 `COUNT`s. Rewritten by hand as one grouped query | [batched aggregates](../idea/04-batching.md) |
| 7 | Bullet flags the preloader's own loads as "unused eager loading", so each app grows a safelist | rows are held unread, nothing to flag → [overfetch](../idea/07-overfetch.md) |

## The lesson for AI-written code

Three of the apps tell their coding agents, in `CLAUDE.md` or a gate, *never write `includes`, the preloader handles it*. That is true for one shape and false for the 13 read shapes in [coverage-probe.md](coverage-probe.md). An agent that follows the rule writes `.where` and `.count` in loops with a clear conscience.

So the rule has to become true. That is the project.
