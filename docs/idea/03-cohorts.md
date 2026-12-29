# 👥 Cohorts: who belongs with whom

A **cohort** is a set of records the code will probably treat alike. It is the unit of every batch. Finding more cohorts means fixing more N+1s.

## Where cohorts come from

| Source | Example | Handled today by |
|---|---|---|
| One query's result | `Author.all.to_a` | all gems |
| A batch's result | all books of 50 authors: **one** cohort of 500, not 50 of 10 | all gems |
| Children of a JOIN | `eager_load(:books)` | Goldiloader, ar_lazy_preload |
| Records found one by one at one line | `ids.map { \|id\| Author.find(id) }` | nobody |
| Records from a cache | `Rails.cache.fetch { authors }` | Goldiloader, by an explicit helper |
| Slices of `find_each` | each 1,000 is a cohort | all gems |
| Plain values from `pluck` / `ids` | `ids.each { \|id\| Author.find(id) }` | nobody |

The last row is the strongest version of an idea worth naming.

## Key provenance: batching without an association

```ruby
books.each { |book| Author.find_by(id: book.author_id) }
```

There is no association call to hook. But the values come from somewhere:

1. First lookup, value `7`: run it alone, remember the template *Author by id* and the value.
2. Second lookup, value `9`: look for a live cohort with a key column that holds **both** 7 and 9.
3. `books.author_id` holds both. So the loop is walking that column: fetch the authors for all its values.

**Compare key domains, not numbers.** `authors.id` and `books.author_id` point at *Author*; `books.id` holds 7 and 9 too, but points at *Book*. The [spike](../research/spike.md#one-lesson) got this wrong at first and loaded 100 rows for nothing. Answers stayed right, because a row is handed out only to the exact key that asked.

Domain of a column: the primary key belongs to its own model; a `belongs_to` foreign key belongs to its target; anything else has no domain and never matches.

The same rule covers `Model.where(foreign_key: id)`, `Model.find(id)` and `Model.exists?(id)`.

## Weak by design

| Rule | Why |
|---|---|
| Records point to the cohort; the cohort points back **weakly** | one kept record must not keep 10,000 alive. Django 6.1 does the same with its peers |
| Peers that were collected are skipped | nobody can read them any more |
| The cohort never goes into `Marshal`, YAML or a cache store | a dumped record would drag its siblings along |
| `dup`, `clone` and `reload` leave the cohort | the copy is a new question |
| A cohort belongs to one thread or fiber | another thread reading the record gets plain Rails |

## Mixed cohorts

- **STI:** one cohort, split by whether the class has the association.
- **Polymorphic:** one cohort of owners; loading fans out to one query per target class.
- **Different columns selected:** only records that carry the needed key take part.
- **Different database, shard or role:** never in one cohort.
