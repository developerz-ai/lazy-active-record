# 🔢 Counts

Batching turns 50 `COUNT`s into one. **The database still walks every row it counts.** 50 authors with 10,000 books each is half a million index entries either way: one trip, the same work. So counts need a second answer.

## The ladder

Take the first step that applies. The first four are automatic.

| # | Step | Rows walked | Who acts |
|---|---|---|---|
| 1 | **Don't count.** The list is loaded, or the profile says it is about to be: answer from it | none extra | autopilot |
| 2 | **Stop at one.** `.any?`, `.exists?`, `.empty?` need one row per owner, never a count | 1 per owner | autopilot |
| 3 | **One scan for many counts.** `where(status: "open").count` and `where(status: "done").count` for the same owners become one statement with `FILTER`, or `GROUP BY owner, status` | each row once, not once per tab | autopilot |
| 4 | **Use the counter that exists.** `.size` with a declared `counter_cache` reads a column | none | Rails already; autopilot keeps out of the way |
| 5 | **Cap it.** A badge that shows "99+" needs `LIMIT 100` inside the count | ≤ 100 per owner | report |
| 6 | **Keep a counter.** Written once per change, read for free | none | report writes the migration |

### Not automatic, on purpose

| Tempting | Why not |
|---|---|
| Answer `.count` from an existing `counter_cache` column | Rails' `.count` always asks the database, and these columns drift after `delete_all`, `update_all` or raw SQL. A drifted number is a different answer → [decision 002](../decisions/002-results-never-change.md). The report says "use `.size`" |
| See `count > 0` and return early | the caller would receive a wrong number. The report rewrites it to `.exists?` |
| `reltuples` estimates | an estimate is a different answer. Suggested only for "about 2 million rows" labels |
| Cache counts between requests | another process may write. Without a write signal it is a guess |

## Finding the missing counters

Bullet says "need counter cache" when a page calls `.size` on every row. True, but it cannot say whether it is *worth* it. Autopilot sees both sides:

```
gain  =  reads/hour  ×  rows walked per read  ×  cost per row
cost  =  writes/hour ×  cost of one counter write
```

Rows walked come from the counts themselves; writes come from the [epoch](09-correctness.md#epochs) hooks. Findings are ranked by gain, so the first one is worth the most. What a finding should look like (made-up traffic):

```text
EXPENSIVE COUNT  app/views/authors/_row.erb:7  author.books.count
  walked 419,917 rows for 49 answers, 1 statement (already batched)
  WRITES  about 12 an hour
  FIX     counter_cache, because writes per author are rare:
            1. add_column :authors, :books_count, :bigint, null: false, default: 0
            2. belongs_to :author, counter_cache: { active: false }
            3. backfill in batches, then drop `active: false`
            4. here: author.books.size
  CHECK   bin/rails test test/views/authors_test.rb
```

`active: false` is Rails' own safe path: the counter is kept up to date while reads still ask the database.

### Which counter

| Situation | Suggest |
|---|---|
| Few writes per parent | Rails `counter_cache` |
| Busy parent: many children written at once | **not** a plain counter. Every insert locks the same parent row. A slotted counter ([gem](https://github.com/evilmartians/activerecord-slotted_counters)) or the ledger below |
| Count with a condition | a conditional counter ([counter_culture](https://github.com/magnusvk/counter_culture)), or a partial index if walking the matches is cheap |
| Children changed by raw SQL, `delete_all` or cascades | the ledger. Callback counters miss these and drift |
| No index on the foreign key | the index first. Everything else is second |
| Total for pagination | a paginator without a total, or a capped count |

## The big one: a counter ledger

A counter column has two problems: it **drifts**, and it **locks the parent**. A ledger has neither.

```
books_ledger (owner_id, delta)

insert 3 books for author 5   →  row (5, +3)
delete_all 2 of them          →  row (5, −2)
count for author 5            →  SUM(delta) = 1
```

- **Exact.** Database triggers write the deltas, so raw SQL, `delete_all` and cascades are counted. The delta commits or rolls back with the change, so every snapshot agrees.
- **No waiting.** Writers add rows, they never update a shared one.
- **Small.** A background fold merges each owner's rows into one.
- **Then automatic.** Where a ledger exists, `.count`, `.size` and `.exists?` read it. No code changes, and because it is exact this is allowed by decision 002.

Tried on PostgreSQL 18.7: no difference from a real count after 8 kinds of writes, and 49 rows read instead of 419,917. A second writer on the same author was not blocked, while with a counter column it was. → [the experiment](../research/counter-ledger.md)

The gem never changes a schema by itself. The report offers the migration; a person or an agent commits it.

| Limit | Handling |
|---|---|
| MySQL does not fire triggers for foreign-key cascades | refuse a ledger on such tables |
| Each write statement costs one more insert per owner | the ranking above decides if it pays |
| Triggers can be disabled (bulk loads, replication roles) | a periodic check compares and repairs; until it passes, `.count` counts |
| Conditions (`where(published: true)`) | one ledger per condition, only for the few that rank high |

`sum(:amount)` works the same way: the delta carries the amount. That is a later step.
