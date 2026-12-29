<h1 align="center">Lazy Active Record 🦥</h1>

<p align="center"><strong>Autopilot for Active Record. Every N+1 batched, nothing loaded that nobody reads. On by default.</strong></p>

> ## ⚠️ Status: idea stage
>
> The gem is a placeholder that reserves the name and does nothing. This repository holds the design, the research and the measurements behind it. Everything under "How it will feel" is a target.

## How it will feel

```ruby
gem "lazy_active_record"   # the whole setup
```

```ruby
Author.all.each do |author|
  author.books.each { … }                        # batched
  author.books.where(published: true).each { … } # batched
  author.books.count                             # batched
  author.books.order(:sold).last                 # batched, one row per author
  Publisher.find_by(id: author.publisher_id)     # batched
end

Author.includes(:books, :awards, books: :reviews)  # a hint: what nobody reads never loads
```

No `enabled do … end`. No scopes. No list of models. No rewrite of old code.

## Why

**`includes` asks people to keep two distant pieces of code in sync by hand.** In an old app they drifted apart years ago: some eager loads are missing, others load data nobody reads. Coding agents make it worse, because they cannot see a query count.

Existing automatic gems fix one shape, the plain `author.books`. We measured 27 shapes on three of them ([method, code and full tables](docs/research/coverage-probe.md)):

| 20 authors, 10 books each. Queries / rows | Plain Rails | jit_preloader | Goldiloader | ar_lazy_preload | Our spike, warm |
|---|---:|---:|---:|---:|---:|
| `author.books` | 21 / 220 | 2 / 220 | 2 / 220 | 2 / 220 | 2 / 220 |
| `author.books.count` | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 2 / 20 |
| `author.books.where(…)` | 21 / 120 | 21 / 120 | 21 / 120 | 21 / 120 | 2 / 120 |
| `author.books.order(…).first` | 21 / 40 | 21 / 40 | 21 / 40 | 21 / 40 | 2 / 40 |
| `Book.where(author_id: author.id)` | 21 / 220 | 21 / 220 | 21 / 220 | 21 / 220 | 3 / 230 |
| association scope with `limit(3)` | 21 / 80 | 2 / 23 ❌ | 21 / 80 | 2 / 23 ❌ | 2 / 80 |
| only the first author is read | 2 / 30 | 2 / 220 | 2 / 220 | 2 / 220 | 2 / 30 |
| `includes` nobody reads | 3 / 620 | 3 / 620 | 3 / 620 | 3 / 620 | 1 / 20 |

❌ = wrong rows. The spike is a 223-line [throwaway prototype](docs/research/spike.md) on SQLite, not a product. Nothing was timed, so there is no speed claim here.

## The ideas

| | |
|---|---|
| 👥 [Cohorts](docs/idea/03-cohorts.md) | a record remembers who it was loaded with, and so do the *values* read from it |
| 🧮 [Batch any shape](docs/idea/04-batching.md) | grouped aggregates, top N per owner, `UNION ALL` for the rest |
| 🎯 [Rent, then buy, then learn](docs/idea/05-when-to-load.md) | one query for one reader, one batch for many, and a profile that remembers which it was |
| 💡 [Eager loads are hints](docs/idea/06-eager-loading-as-hints.md) | old `includes` stop mattering, right or wrong |
| 🪶 [Load less](docs/idea/07-overfetch.md) | unread rows stay raw bytes; unread heavy columns stay in the database |
| 🔢 [Cheap counts](docs/idea/08-counts.md) | one scan for many counts, and a report that finds missing counter caches worth having |
| ⚖️ [Same answers as Rails](docs/idea/09-correctness.md) | writes make unread batches stale; when in doubt, plain Rails runs |
| 🤖 [Reports an agent can act on](docs/idea/11-ai-agents.md) | what cannot be batched is named, with the fix |

All 41 are on [one page](docs/idea/14-tricks.md). Many come from elsewhere: Goldiloader, Django 6.1, Ebean, Hibernate, Prisma, Haxl and a few papers → [prior art](docs/research/prior-art.md).

## Read on

- **[Docs site](https://developerz-ai.github.io/lazy-active-record/)**, or [docs/](docs/README.md) here
- [Seed](docs/idea/00-seed.md): the pitch and the four pillars
- [Roadmap](docs/roadmap.md): proof first, then features
- [Open questions](docs/idea/16-open-questions.md): old Rails versions, column pruning, and more

## Taking part

The most useful thing now is a query shape we missed, or a case where batching would change an answer. Open an issue with the smallest code that shows it.

This is an [AI-first project](docs/idea/15-ai-first.md): agents from [developerz.ai](https://developerz.ai) will build, review, release and maintain it behind machine gates, like [Wurk](https://github.com/developerz-ai/wurk) and [fast_rspec](https://github.com/developerz-ai/fast_rspec).

## Credits

The starting point is [clio/jit_preloader](https://github.com/clio/jit_preloader) by Kyle d'Oliveira and contributors. This is an independent redo, not a fork, and is not affiliated with, or endorsed by, Clio, Rails or the Rails Foundation.

## License

[MIT](LICENSE)
