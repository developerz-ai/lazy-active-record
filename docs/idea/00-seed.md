# 🌱 Seed

**Autopilot for Active Record.** Add one gem and every query in the app loads what it uses, when it uses it, in as few round trips as possible. Missing `includes`? Batched anyway. Useless `includes`? Never runs. No blocks, no scopes, no flags, no rewrite.

```ruby
gem "lazy_active_record"
```

That line is the whole setup.

## Who it is for

| Who | Their problem |
|---|---|
| Teams with an old Rails app | hundreds of N+1s, and hundreds of `includes` nobody dares to delete |
| Teams with a new Rails app | the same, in a year |
| Coding agents, and people reviewing them | an agent cannot see a query count, so it writes `.count` in a loop and `includes(:everything)` to be safe |

## Four pillars

All four must stay true.

1. **On by default, everywhere.** Installing is enabling. There is no `enabled do … end`, no per-query opt-in, no list of models. One kill switch for incidents. → [decision 001](../decisions/001-autopilot-on-by-default.md)
2. **Same answers as plain Rails.** Only the number, timing and shape of queries may change. When a trick cannot prove that, plain Rails runs. → [decision 002](../decisions/002-results-never-change.md)
3. **Hand-written eager loading is a hint, not an order.** Old `includes` / `preload` / `eager_load` stop mattering: harmless when wrong, unneeded when missing. → [decision 003](../decisions/003-eager-loading-is-a-hint.md)
4. **It learns.** The second run of a page is smarter than the first, with no profile files to manage.

**The project itself is AI-first**: built, released and maintained by agents, behind machine gates → [decision 004](../decisions/004-ai-first.md).

## What "fix every N+1" means here

| Class | Goal |
|---|---|
| Reads that repeat with the same shape | batched automatically, always |
| Data loaded and never read | not loaded, or held as raw bytes and dropped |
| Work that stays expensive in one query, such as counting a million rows | the report names it, with the counter to add |
| Reads whose next argument depends on the last answer | cannot be batched by anyone: report the line and the rewrite |
| One write per row | callbacks must run per row: report it, suggest the bulk form |

"Autopilot fixes it" or "autopilot tells you exactly what to change". Never silence.

## Not goals

- A new query DSL, or loader classes to write. Code stays plain Active Record.
- An identity map or a second cache. Rails' query cache keeps its job.
- Replacing indexes or fixing one slow query. It fixes *how many* and *how much*.
- Parity with jit_preloader's API. Its helpers become unnecessary → [migration](12-legacy-apps.md#coming-from-another-gem).

## Status

Idea stage. The gem is a [placeholder](../decisions/005-name.md) that reserves the name and does nothing. A throwaway [spike](../research/spike.md) shows the hooks exist and the [probe](../research/coverage-probe.md) shows the size of the gap.

## Read in this order

| File | Question it answers |
|---|---|
| [01-problem](01-problem.md) | what exactly goes wrong in real apps |
| [02-architecture](02-architecture.md) | the parts and how a read flows through them |
| [03-cohorts](03-cohorts.md) | which records belong together |
| [04-batching](04-batching.md) | how N queries of any shape become one |
| [05-when-to-load](05-when-to-load.md) | when to batch, how much, and how it learns |
| [06-eager-loading-as-hints](06-eager-loading-as-hints.md) | what happens to old `includes` |
| [07-overfetch](07-overfetch.md) | rows and columns nobody reads |
| [08-counts](08-counts.md) | why a batched `COUNT` is still expensive, and what to do |
| [09-correctness](09-correctness.md) | how answers stay identical |
| [10-autopilot](10-autopilot.md) | default-on in production: limits, failure, kill switch |
| [11-ai-agents](11-ai-agents.md) | catching what coding agents get wrong |
| [12-legacy-apps](12-legacy-apps.md) | adding it to an old app |
| [13-testing](13-testing.md) | proof, with fast_rspec |
| [14-tricks](14-tricks.md) | every trick on one page |
| [15-ai-first](15-ai-first.md) | who builds it, what gates it, what people keep |
| [16-open-questions](16-open-questions.md) | what is not decided |
