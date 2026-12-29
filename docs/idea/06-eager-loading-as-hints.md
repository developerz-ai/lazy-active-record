# 💡 Hand-written eager loading becomes a hint

A legacy app has hundreds of `includes`. Some are vital, some dead, nobody knows which. Autopilot makes the question irrelevant.

| Written by hand | Read by the page | Plain Rails | Autopilot |
|---|---|---|---|
| `includes(:books)` | yes | loaded up front | loaded on first read, for everyone at once |
| `includes(:books)` | **no** | loaded for nothing | **never loaded** |
| *(missing)* | yes | N+1 | batched |
| `includes(:books)` | only `.count` | loaded, and `COUNT` still runs per row | one grouped `COUNT` |

A hint still carries information: *the author expected this for everyone*. So a hinted association skips the "rent" step and batches on first read.

## Which ones can wait

| Form | Treatment |
|---|---|
| `preload(:x)`, `includes(:x)` with no reference to `x`'s table | hint |
| `eager_load(:x)`, nothing else mentions `x`'s table | hint. A `LEFT OUTER JOIN` that nobody filters on does not change which owners come back |
| `includes(:x).where(x: { … })`, or `references`, or ordering by `x` | **keep the JOIN**, exactly as written |
| `eager_load` + `limit` | hint when nothing references `x`; Rails then also skips its extra "distinct ids" query |
| `strict_loading` relations | a hinted association counts as loaded and never raises |

### Why the JOIN form must stay

```ruby
Author.includes(:books).where(books: { published: true })
```

Here `author.books` holds **only the published ones**. Loading it later without the filter would return more rows. That is a different answer, so this form runs untouched. Its children still join a [cohort](03-cohorts.md), so whatever is read *below* them is batched.

Later, once the profile shows `books` is never read: keep the JOIN for the filter, drop its columns from the `SELECT`.

## Flush points

`includes` also means *"as of now"*. A hint must be honoured before anything could change the answer. It loads immediately when:

| Event | Why |
|---|---|
| a write is about to touch the hinted table | plain Rails would have the rows from before it |
| the transaction it was read in ends | same snapshot |
| the connection role or shard changes | the read must go where the owners came from |
| the owner is marshalled, cached, or read from another thread | that copy or thread must see what plain Rails would have loaded |
| `association(:x).target` is read directly | the app looks under the hood |

`author.books.loaded?` answers `true` for a hinted association, as it does today.

This is the *flush before a write* rule from the Sloth paper. Reads the app never declared follow a different rule, [drop after a write](09-correctness.md#two-rules-for-writes), because plain Rails would have read them later anyway.

## Deleting the old ones

Nothing has to be deleted. When someone wants to, the report lists each eager load with how often it was read, and an agent can remove the dead ones → [11-ai-agents](11-ai-agents.md).
