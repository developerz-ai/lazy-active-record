# 🪶 Overfetch: load less

N+1 is too many trips. Overfetch is too much luggage. Fixing the first carelessly makes the second worse.

## Rows

| Trick | Saves |
|---|---|
| **Hints** instead of eager loads | whole associations nobody reads → [06](06-eager-loading-as-hints.md) |
| **Rent, then buy**, slow start, cost rule | siblings nobody reads → [05](05-when-to-load.md) |
| **Top N per owner** | candidate rows of "latest" and "first three" → [04](04-batching.md#top-n-per-owner) |
| **The shelf holds raw rows** | building objects, casting types and running `after_find` / `after_initialize` for records nobody claims |
| **No sibling JOINs** | books × awards fan-out: two statements, never one product |
| **Aggregates stay aggregates** | loading 500 books to answer `.size` |

The shelf matters most. A batched row is only bytes until its owner asks for it. A wasted row then costs transfer and a little memory, not an Active Record object. It also means callbacks run only for records the app really receives, as in plain Rails.

## Columns

Rails already records which columns each object had read: `record.accessed_fields`. So a call site can learn its own `SELECT` list.

1. **Learn.** For each call site, union the columns read over many runs.
2. **Prune heavy ones only.** `text`, `json`, `jsonb`, `bytea`/`blob`, arrays: columns whose average width, from the database's own statistics, is large. Dropping an integer saves nothing and adds risk.
3. **Load late, for the whole cohort.** If a pruned column is read after all, one query fetches *that column* for all siblings, and the site stops pruning it. Django 6.1's `FETCH_PEERS` does this for deferred fields. The older Ruby gems load it per record, which is a fresh N+1.

The late path hangs on the branch that would raise `MissingAttributeError`, so a normal read pays nothing.

| Always loaded in full when | Why |
|---|---|
| the record is changed, saved, locked, duplicated, marshalled or serialised whole (`attributes`, `as_json`) | the app wants everything |
| the model has `after_find` or `after_initialize` callbacks | they may read anything |
| the app wrote its own `select` | it already decided |
| the late value could come from another point in time than the row | outside a snapshot, compare `updated_at` / `lock_version`; if they differ, follow the app's normal race rules and keep the column unpruned at that site |

This is the riskiest trick here. It ships last → [roadmap](../roadmap.md).

## Whole records for one value

`books.map(&:id)` and `books.sum(&:pages)` build full objects to read one column. Column learning shrinks the `SELECT` by itself. The report also suggests `pluck` or `sum(:pages)`, since only the app can skip building the objects.
