# 🧾 Experiment: an exact counter without a lock

The idea is in [counts](../idea/08-counts.md#the-big-one-a-counter-ledger). Run on 2026-12-29 on PostgreSQL 18.7 in a throwaway container: 50 authors, 500,000 books, one trigger per kind of statement writing deltas to a ledger.

## Exactness

After each step, count of owners whose `SUM(delta)` differs from `COUNT(*)`:

| Step | Owners that differ |
|---|---:|
| bulk insert of 500,000 rows | 0 |
| raw `DELETE` | 0 |
| raw `UPDATE` moving rows to another owner | 0 |
| foreign key set to `NULL` | 0 |
| `ON DELETE CASCADE` from the parent | 0 |
| read inside an open transaction | 0 |
| `ROLLBACK` | 0 |
| `ROLLBACK TO SAVEPOINT` | 0 |
| after folding 153 ledger rows into 50 | 0 |

## Work to answer "how many books has each of these 49 authors?"

| | Rows read from the child table or ledger | Buffers |
|---|---:|---:|
| `COUNT(*) … GROUP BY`, index-only scan, freshly vacuumed | 419,917 | 404 |
| `SUM(delta)` from the folded ledger | 49 | 3 |

This is the best case for the plain count. Without a recent vacuum it also visits the table.

## Two writers, one author

The first session inserts a book for author 5 and stays open. The second does the same with `lock_timeout = 500ms`.

| | Second session |
|---|---|
| counter column on `authors`, as `counter_cache` does | `canceling statement due to lock timeout` |
| ledger | committed at once, and the ledger stayed exact |

## Not tested

Time. Write overhead. A fold running while others write. Partitioned tables, `TRUNCATE`, logical replication, MySQL and SQLite.

## The trigger

Without its `TRUNCATE` branch, which was not exercised.

```sql
CREATE TABLE books_ledger (owner_id bigint NOT NULL, delta bigint NOT NULL);
CREATE INDEX ON books_ledger (owner_id) INCLUDE (delta);

CREATE FUNCTION led() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    INSERT INTO books_ledger
    SELECT author_id, count(*) FROM new_rows WHERE author_id IS NOT NULL GROUP BY 1;
  END IF;
  IF TG_OP IN ('DELETE', 'UPDATE') THEN
    INSERT INTO books_ledger
    SELECT author_id, -count(*) FROM old_rows WHERE author_id IS NOT NULL GROUP BY 1;
  END IF;
  RETURN NULL;
END $$;

CREATE TRIGGER led_i AFTER INSERT ON books
  REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION led();
CREATE TRIGGER led_d AFTER DELETE ON books
  REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION led();
CREATE TRIGGER led_u AFTER UPDATE ON books
  REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION led();

-- fold: one statement, so a snapshot sees the old rows or the new one, never both
WITH gone AS (DELETE FROM books_ledger RETURNING owner_id, delta)
INSERT INTO books_ledger SELECT owner_id, sum(delta) FROM gone GROUP BY 1;
```
