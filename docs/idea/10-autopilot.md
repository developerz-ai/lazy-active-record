# ✈️ Autopilot: on by default, in production

## Setup

```ruby
gem "lazy_active_record"
```

There is nothing else. No initializer, no block, no scope, no list of models, no per-environment switch. Development, test, production, jobs, console and rake tasks all behave the same, so a test exercises what production runs.

## What we refuse to offer

| Not offered | Why |
|---|---|
| `LazyActiveRecord.enabled { … }` | the N+1 is always in the code nobody wrapped |
| `.auto(true)` on a relation | the same, one query at a time |
| "enable for these models" | a list someone must maintain is `includes` again |
| a tuning file | the profile learns; a knob would be set once and rot |
| "observe only" as the default | it would stay that way forever |

If a trick is not safe enough to be on for everyone, it is not finished, and it does not ship.

## The one switch

```bash
LAZY_ACTIVE_RECORD=off
```

Read at boot. Everything off, plain Rails, no patched behaviour left. For incidents, and for answering *"is it the gem?"* in one restart. `LAZY_ACTIVE_RECORD=off:columns` turns off one trick family during an incident; every such use is a bug report for us.

## Safe to leave on

| Risk | Guard |
|---|---|
| Rails changes a private method | each hook checks what it patches; on mismatch it stays off and logs once |
| A bug in the gem | an internal error is caught, counted and reported, that call runs as plain Rails, and the trick is benched for that site. Errors from the app or the database are never swallowed |
| Memory | shelf capped per batch and per request; the oldest unread rows go first; weak cohorts |
| Runaway batches | key cap, byte budget, slow start |
| Overhead where there is no N+1 | the budget below |
| `statement_timeout` | on a batch timeout: halve the batch, then plain Rails |
| Connection poolers | no session state and no temp tables |

## Overhead budget

Targets to hold in CI once code exists. None is measured yet.

| Path | Budget |
|---|---|
| `Model.find(id)` then attribute reads | no measurable change |
| loading 1,000 records, no association read | ≤ 1 extra allocation per result, not per record; ≤ 2 % time |
| first read of an association, cold | ≤ 5 µs of bookkeeping |
| claim from the shelf | cheaper than a query-cache hit |
| memory per call site in the profile | ≤ 1 KB, bounded number of sites |

A benchmark that misses its budget blocks the release.

## Seeing what it does

Autopilot that hides is autopilot nobody trusts.

- **Log line:** batched SQL is named and says why: `Book Load (batched for 49 of 50 Author, app/views/authors/_row.erb:3)`.
- **Notifications:** `batched`, `unbatchable`, `unread_hint`, `disabled_hook`, all under `.lazy_active_record`. Any APM can subscribe.
- **SQL comment:** through Rails' own query log tags, so a DBA sees the source line in the database's statistics.
- **Report:** what was saved and what is left to fix → [11-ai-agents](11-ai-agents.md).
