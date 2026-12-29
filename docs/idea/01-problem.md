# 🩻 The problem

Two opposite bugs with one cause: **the code that loads the data is far from the code that uses it.** `includes` asks a human, or an agent, to keep the two in sync by hand, forever.

## Too many queries

```ruby
Author.all.each do |author|
  author.books.each { … }                       # A  plain read
  author.books.where(published: true).each { … } # B  filtered
  author.books.count                            # C  aggregate
  author.books.order(:sold).last                # D  top one
  Publisher.find_by(id: author.publisher_id)    # E  raw key lookup
end
```

Existing gems fix **A** only. B to E are at least as common in real code: see the counts in [legacy-evidence](../research/legacy-evidence.md) and the measurements in [coverage-probe](../research/coverage-probe.md).

## Too much data

| Shape | Example | Why it survives |
|---|---|---|
| Unread eager load | `includes(:tags, :author, comments: :user)`, page shows a title | the view changed, the controller did not. Deleting it feels risky |
| Over-batching | one record's association is read, the gem loads it for 1,000 | "first touch loads all" is a guess |
| Wide rows | `transcript.id` loads the whole transcript | `SELECT *` is the default |
| Candidate rows | `has_one :latest, -> { order(…) }` preloads every version of every row | plain preload cannot say "one per owner" |
| JOIN fan-out | `eager_load(:books, :awards)` returns books × awards rows per author | a JOIN multiplies sibling collections |
| Counting to show a number | `author.books.count` walks every book, batched or not | nobody sees rows that were only counted |
| Records for one value | `books.map(&:id)` | builds full objects to read one integer |

## Why the usual answers fail

| Answer | Why it does not hold |
|---|---|
| "Add `includes`" | right on the day it is written. It cannot help `.where`, `.count` or lookups at all |
| `eager_load` | same, plus fan-out, plus it changes what a `where` means |
| Bullet, Prosopite | they report. On a legacy app the report is a backlog |
| `strict_loading` | turns a slow page into a broken page |
| Existing automatic gems | fix A; overfetch on partial reads; some return wrong or stale rows |
| Review harder | the N+1 is invisible in the diff: the loop is in one file, the association call in another |

## The same story with an AI writing the code

An agent sees a file, not a query log. It knows `includes` is "good" and adds it where nothing reads it. It does not know that `author.books.count` ignores what was included. Both mistakes pass every test, because tests have three rows. → [11-ai-agents](11-ai-agents.md)
