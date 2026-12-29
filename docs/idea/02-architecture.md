# 🏗️ Architecture

One reason to change per part. Names are working names.

```
 app code: author.books.where(published: true)
                    │
        ┌───────────▼───────────┐
        │ Hooks                 │  thin prepends on Active Record; no logic
        └───────────┬───────────┘
        ┌───────────▼───────────┐     ┌──────────────┐
        │ Cohorts               │◄────┤ who was      │  siblings, by weak reference
        └───────────┬───────────┘     │ loaded with  │
        ┌───────────▼───────────┐     │ whom         │
        │ Template              │     └──────────────┘
        │ same query, minus the owner's key
        └───────────┬───────────┘
        ┌───────────▼───────────┐     ┌──────────────┐
        │ Planner               │◄────┤ Profile      │  what this call site did before
        │ alone, some, or all?  │     └──────────────┘
        └───────────┬───────────┘
        ┌───────────▼───────────┐
        │ Batcher               │  IN · GROUP BY · top N per owner · UNION ALL
        └───────────┬───────────┘
        ┌───────────▼───────────┐     ┌──────────────┐
        │ Shelf                 │◄────┤ Epochs       │  writes make shelved rows stale
        │ raw rows not yet read │     └──────────────┘
        └───────────┬───────────┘
                    ▼
        this owner's records, exactly as Rails would return them
```

| Part | Owns | Never does |
|---|---|---|
| **Hooks** | the few methods we prepend; a version guard for each | decide anything |
| **Cohorts** | sibling lists, key domains | keep records alive |
| **Template** | "is this the same question?" | run SQL |
| **Planner** | the choice: alone, a slice, or all | know SQL dialects |
| **Profile** | per-call-site history, bounded | block a request |
| **Batcher** | writing the batched SQL per database | choose when |
| **Shelf** | raw result rows waiting to be claimed | hand out a stale row |
| **Epochs** | write tracking | read data |
| **Report** | counters, notifications, the agent-facing output | change behaviour |

## One read, step by step

1. `Author.all.each` runs. The 50 authors form a cohort. Nothing else is loaded.
2. The first `author.books.where(published: true)` arrives. The template is "books of owner, published". This call site has no history.
3. The planner says **alone**: run plain Rails. One owner, one query.
4. The second author asks the same template. The planner says **all**: one query for the other 49 owners, minus those already answered.
5. Rows go on the shelf unbuilt. This author claims theirs, and only then do they become records.
6. Authors 3 to 50 claim from the shelf. No SQL.
7. Total: 3 queries, not 51. The profile now says "this site reads everyone", so the next request uses 2.

## Hooks

Small surface, because each one is a debt to a private API.

| Hook | Catches |
|---|---|
| `Relation#exec_queries` | cohort birth, filtered association reads, hints |
| `Relation#calculate`, `#exists?`, `#pluck` | aggregates on association relations |
| `CollectionProxy` forwards of the same | the same calls made straight on `author.books` |
| `Association#load_target`, singular `reader` | plain reads |
| `find_by`, `find` | raw key lookups, records found one by one |
| the missing-attribute path of `_read_attribute` | a late column read; costs nothing when the column is there |
| `sql.active_record` | write epochs, counters |

**A hook that does not match the running Rails turns itself off, logs once, and plain Rails continues.** A Rails upgrade may lose a trick. It must never break an app.

## Requirements

`ASSUMPTION:` Ruby ≥ 3.2 (`Thread.each_caller_location`) and Rails ≥ 7.1, on PostgreSQL, MySQL and SQLite through Rails' own adapters. Older Rails is an [open question](16-open-questions.md), and it matters for legacy apps.
