# 🧮 Batching: N queries of any shape into one

## Step 1: is it the same question?

A **template** is the relation with the owner's key removed.

```
author 1:  … WHERE author_id = 1 AND published = TRUE ORDER BY sold DESC
author 2:  … WHERE author_id = 2 AND published = TRUE ORDER BY sold DESC
template:  … WHERE author_id = □ AND published = TRUE ORDER BY sold DESC
```

Same template, same cohort, different owner: batchable. The fingerprint includes every bind except the owner's, so `where(year: 2025)` and `where(year: 2026)` are two templates.

## Step 2: pick a plan

| The app asks | One statement | Missing owner gets |
|---|---|---|
| `author.books` | `WHERE author_id IN (…)`, by Rails' own preloader | `[]` / `nil` |
| `author.books.where(…)` | template `AND author_id IN (…)` | `[]` |
| `.count`, `.sum`, `.maximum`, … | `SELECT author_id, COUNT(*) … GROUP BY author_id` | `0` for count and sum, `nil` for the rest |
| `.size`, on an unloaded association | as `.count`, or the `counter_cache` column when declared | `0` |
| `.exists?`, `.any?`, `.empty?`, `.none?` | `SELECT DISTINCT author_id …` | `false` / `true` |
| `.pluck(:x)`, `.ids` | `SELECT author_id, x …` | `[]` |
| `.first`, `.last`, `.limit(n)`, `has_one` with an order | top N per owner, below | `nil` / `[]` |
| `Model.find_by(key: v)` | `WHERE key IN (…)` over the values of the source column | `nil` |
| A scope that takes the owner | `UNION ALL`, below | `[]` |

One grouped `COUNT` saves trips, not work → [counts](08-counts.md).

### Top N per owner

| Database | Plan |
|---|---|
| PostgreSQL, MySQL 8.0.14+ | the owner keys `CROSS JOIN LATERAL (… LIMIT n)`: one index probe per owner |
| Others, or no index on `(fk, order)` | `ROW_NUMBER() OVER (PARTITION BY fk ORDER BY …) <= n` |

This removes both the 10× overfetch of `has_one` with an order **and** the wrong-rows bug of a limited scope. Rails main has the same idea as an opt-in for declared associations; here it applies to any `.limit(n)` on any association.

### UNION ALL: the universal fallback

When only the *whole relation* differs per owner, ask Rails for each owner's own relation and glue them:

```sql
SELECT 0 AS owner_i, a.* FROM (…owner 0's exact SQL…) a
UNION ALL
SELECT 1 AS owner_i, b.* FROM (…owner 1's exact SQL…) b
```

One round trip, and each arm is the very SQL Rails would have run, so the semantics are right by construction. It saves round trips, not database work. Cap the arms (start at 50) to keep planning time and statement size sane.

## Step 3: shape the key list

| Situation | Do |
|---|---|
| few keys | `IN (…)` |
| many keys, PostgreSQL | `= ANY($1)` with one array bind: one prepared statement for every size |
| many keys, elsewhere | pad the list to the next power of two by repeating a key, so sizes share a statement |
| cohort came whole from one cheap query | reuse that query as a subquery, as Hibernate's `SUBSELECT` does. Only inside a repeatable-read snapshot, or the owners may differ |
| more keys than the cap | slices, run in order |

## Step 4: fuse what is known to follow

With a warm [profile](05-when-to-load.md) the planner knows what comes next.

| Known to follow | Becomes |
|---|---|
| `.count` then `.sum(:pages)`, same template | one `GROUP BY` with both |
| `.any?` then `.each` | the load alone. `any?` is answered from it |
| `.count` then `.each` | the load alone |
| three unrelated associations | three statements at once through Rails' async pool, outside a transaction |
| `book.author.publisher`, both nearly always read | both levels at once |

## Never batched

| Case | Why |
|---|---|
| `lock`, `FOR UPDATE` | taking locks early or in bulk changes behaviour |
| `reload`, `uncached` | the app asked for fresh data |
| `offset`, `group`, `having`, `from`, custom `select` with aggregates | until each has its own proven plan; then this row shrinks |
| `find_by_sql`, `connection.execute` | opaque text |
| Template that differs for every owner | nothing to share. Report it |
| Owners with unsaved children in memory | Rails merges memory and database here. Leave it alone |
