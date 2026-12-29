# 🏚️ Adding it to an old app

The first user is a ten-year-old monolith with no tests on the slow pages.

## Day one

1. Add the gem, deploy to staging, click around.
2. Read the report: trips saved, hints never read, sites it could not batch.
3. Deploy. Nothing to annotate, nothing to delete.
4. If something looks wrong: `LAZY_ACTIVE_RECORD=off`, restart, compare. Send us the difference.

## What an old app contains, and what happens

| Found in the wild | Behaviour |
|---|---|
| dead and vital `includes`, mixed | all hints → [06](06-eager-loading-as-hints.md) |
| `default_scope`, soft delete | part of the template, always applied |
| STI, polymorphic, `has_many :through`, HABTM | batched per class, or left to Rails until proven |
| `after_find` / `after_initialize` with side effects | run only for claimed records |
| composite or odd primary keys, `primary_key:` options | the key comes from the reflection, never assumed to be `id` |
| SQL strings in `where("…")` | text is part of the template; batchable while only the owner's key differs |
| models overriding association readers | the override runs; its `super` is batched |
| several databases, shards, tenants by schema | separate cohorts, separate epochs |
| hand-made preloading: `index_by` hashes, `group_by` | keeps working. It simply never triggers a batch |
| tests that count queries or match SQL | counts go down. Upper bounds pass; exact numbers need an update |

## Coming from another gem

Two gems must not batch the same read. On boot, if one of these is loaded, we name it and say to remove it. We do not try to cooperate.

| Remove | Then |
|---|---|
| `jit_preloader` | delete its initializer. `jit_preload` calls and `has_many_aggregate` / `preload_scoped_relation` methods must become plain Active Record: `author.books.count`, `author.books.where(…)`. The report lists each one with its replacement |
| `goldiloader` | delete it. `goldiload { … }` blocks that run SQL become plain queries; blocks that call services move to N1Loader |
| `ar_lazy_preload` | delete it. `.lazy_preload(…)` calls go away |
| Bullet, Prosopite | keep them if you like. They see fewer repeats, and Bullet's "unused eager loading" has nothing left to flag |

No compatibility shims: a shim would keep the old code alive for ever.

## Older Rails

The oldest apps need this most, and they run old Rails. Private APIs differ in every version, so each one is a real cost. Start at 7.1, go back only when someone will run it. → [open questions](16-open-questions.md)
