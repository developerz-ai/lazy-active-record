# 🌍 How others do it

Read as of 2026-12-29. Star counts and versions move; the links are the source.

## Ruby

| Project | Approach | Take from it | Its limit |
|---|---|---|---|
| [Goldiloader](https://github.com/salsify/goldiloader) (1,669 ★) | automatic, on by default; refuses scopes it cannot batch correctly | the best safety checks in Ruby: limits, `has_one` order, in-memory changes, `:through` scope loss | plain association reads only; batches at first touch |
| [ar_lazy_preload](https://github.com/DmitryTsepelev/ar_lazy_preload) (747 ★) | `lazy_preload`, or automatic by config | context objects, JOIN roots tagged | off by default; the wrong-rows bug on limited scopes |
| [jit_preloader](jit-preloader.md) (202 ★) | automatic by config, plus declared aggregates | grouped aggregates | see its page |
| [N1Loader](https://github.com/djezzzl/n1_loader) (238 ★) | declared batch loaders for anything, not only SQL | batching service calls | every loader is hand-written |
| [graphql-ruby Dataloader](https://graphql-ruby.org/dataloader/overview) | Fibers pause at a load, one batch runs, Fibers resume | batching without a known sibling list | needs an executor that owns the loop; GraphQL has one |
| [Bullet](https://github.com/flyerhzm/bullet) (7,347 ★) | reports N+1, unused eager loading, missing counter cache | it names *unused* eager loading | reports only; a human or an agent must act |
| [Prosopite](https://github.com/charkost/prosopite) (1,931 ★) | same call stack plus same SQL fingerprint, more than once | the precise definition of an N+1 | reports only |
| Lazy column gems: [activerecord_lazy_columns](https://github.com/fatkodima/activerecord_lazy_columns), [lazy_columns](https://github.com/jorgemanrubia/lazy_columns), [columns_on_demand](https://github.com/willbryant/columns_on_demand) | a declared column is left out of `SELECT`, loaded when read | the read hook works | declared by hand; loads per record, which is a new N+1 |

### Rails itself

| Fact | Source |
|---|---|
| Two pull requests for automatic preloading were closed as stale | [#33527](https://github.com/rails/rails/pull/33527), [#34843](https://github.com/rails/rails/pull/34843), linked from [this thread](https://discuss.rubyonrails.org/t/n-1-queries-should-be-the-exception-not-the-easy-trap-to-fall-in/74537) |
| `strict_loading` raises on a lazy load: the error is found, the page breaks | Rails guides |
| `preload` of a scope with `limit` returns too few rows; Rails main (8.2.0.alpha) adds `limits_per_record: true`, off by default, using `LATERAL` or a window function | Active Record `CHANGELOG.md` on main |
| `record.accessed_fields` already tracks which columns were read | `attribute_methods.rb` |

## Other languages

| Project | Approach | Take from it |
|---|---|---|
| **Django 6.1** [fetch modes](https://docs.djangoproject.com/en/6.1/topics/db/fetch-modes/) | `FETCH_PEERS` loads a missing field for every instance of the same QuerySet. Peers are weak references. Covers foreign keys, one-to-one, generic relations **and deferred columns**. `FETCH_ONE` stays the default | weak peers; a late column is fetched for all peers at once |
| **Laravel 12** [automatic eager loading](https://laravel.com/docs/12.x/eloquent-relationships#automatic-eager-loading) | one global call, still marked beta | a mainstream framework took the idea into core |
| **Hibernate** [batch and subselect fetching](https://docs.hibernate.org/orm/current/userguide/html_single/#fetching) | `default_batch_fetch_size` groups pending proxies; `SUBSELECT` reuses the owners' query as a subquery | a batch size cap; a subquery in place of a huge `IN` list |
| **Ebean** [AutoTune](https://ebean.io/docs/query/background/autotune) | profiles which paths and properties each query's **origin (call stack)** used, then tunes `select` and `fetch` for that origin. Profiles the first 5 runs, then 1% | the closest thing to what we want, and it shipped. Its profile is a file someone turns on; ours is live. It does not remove unneeded fetches; we do |
| **Prisma** [query optimization](https://www.prisma.io/docs/orm/prisma-client/queries/advanced/query-optimization-performance) | `findUnique` calls in one tick become one query; relations by `LATERAL` + JSON aggregation | batching raw key lookups, not only relations |
| **Haxl** [engineering post](https://engineering.fb.com/2014/06/10/web/open-sourcing-haxl-a-library-for-haskell/) | loops of fetches batch, run concurrently and dedupe; the fetch cache also gives one consistent view | batching must not change what the program sees |
| **SQLAlchemy** [loader strategies](https://docs.sqlalchemy.org/en/20/orm/queryguide/relationships.html) | `selectinload`, `joinedload`, `raiseload` as strategies | the way to load is a strategy, separate from what to load |
| **EF Core** [split queries](https://learn.microsoft.com/en-us/ef/core/querying/single-split-queries) | splits a multi-collection JOIN, which multiplies rows (10 posts × 10 contributors = 100 rows) | never JOIN two collections side by side |
| **Ecto** | an unloaded association is a `NotLoaded` struct, never a query | the opposite bet: no magic. Good for new code, no help for a legacy app |

## Papers

| Paper | Finding we use |
|---|---|
| Ibrahim & Cook, *Automatic Prefetching by Traversal Profiling*, ECOOP 2006 ([slides](https://www.cs.utexas.edu/~wcook/papers/AutoFetch/ecoop2006.pdf)) | the stack trace predicts what a query's results will be used for; prefetch the paths above a probability threshold. A query string or a line number alone is not enough: one helper serves many callers |
| Cheung, Madden & Solar-Lezama, *Sloth*, SIGMOD 2014 ([page](https://people.eecs.berkeley.edu/~akcheung/papers/sigmod14.html)) | delaying queries exposes batches across loops, branches and methods; up to 3× less page load time on two applications |
| Yang et al., *How not to structure your database-backed web applications*, ICSE 2018 ([PDF](https://hyperloop-rails.github.io/220-HowNotStructure.pdf)) | 12 Rails apps, 204 issues, 9 anti-patterns. Fixes gave a 2× median speedup, mostly in under 5 lines. Tools for *over*-eager loading barely exist: one search page loading 405 products pulled in 276,220 `option_values` |
| Touma et al., *CAPre*, 2020 ([arXiv](https://arxiv.org/abs/2005.11259)) | static analysis can predict prefetches with no runtime cost: a source of warm profiles later |
| Dente, Satriani & Papotti, *Constraint Decay*, 2026 ([arXiv](https://arxiv.org/abs/2605.06445)) | data-layer defects are the leading root cause of failures when coding agents write backends |

## The gap

| | Batches plain reads | Batches `.where` / `.count` / lookups | Removes unread eager loads | Learns | Automatic by default |
|---|:-:|:-:|:-:|:-:|:-:|
| Goldiloader | ✅ | — | — | — | ✅ |
| jit_preloader, ar_lazy_preload | ✅ | — | — | — | — |
| Django 6.1, Laravel 12 | ✅ | — | — | — | — |
| Ebean AutoTune | ✅ | — | — | ✅ | — |
| Prisma | ✅ | key lookups | — | — | ✅ for lookups |
| **Lazy Active Record (idea)** | ✅ | ✅ | ✅ | ✅ | ✅ |

No project found here does all five. That is the reason to build this one.
