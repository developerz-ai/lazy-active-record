# 005 — The gem is called `lazy_active_record`

Status: accepted
Date: 2026-12-29
Supersedes: —

## Context

The name must say what it does, be free on RubyGems, and be safe to use. On 2026-12-29 `lazy_active_record`, `lazy-active-record` and `lazyactiverecord` were all free. The [Rails trademark policy](https://rubyonrails.org/trademarks), read the same day, covers "Rails", "Ruby on Rails" and the logo.

## Decision

Repository `lazy-active-record`, gem `lazy_active_record`, module `LazyActiveRecord`. The 0.0.x placeholder reserves the name: it loads, says it is a placeholder, and changes nothing. We state that the project is independent of Rails.

## Alternatives considered

- **`auto_preloader`** — why not: names one mechanism, and preloading is the smaller half.
- **`nplusnone`** — why not: names one bug, and overfetching is the other half.

## Consequences

- Easier: one line in a `Gemfile` today and later, with no rename.
- Harder: until M1 people may install it and find nothing. The gem says so when it loads.
- Revisit when: the Rails Foundation asks.
