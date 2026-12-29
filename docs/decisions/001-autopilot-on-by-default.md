# 001 — Everything is on by default, with no opt-in of any kind

Status: accepted
Date: 2026-12-29
Supersedes: —

## Context

The target is old apps, new apps and agent-written code, where nobody knows where the N+1s are. An N+1 lives in the code nobody thought about, so any opt-in misses it. jit_preloader and ar_lazy_preload are off by default.

## Decision

Adding the gem turns on every shipped trick, in every environment, for every model. There is no enabling block, scope, model list or config file. One boot-time kill switch, `LAZY_ACTIVE_RECORD=off`, exists for incidents.

## Alternatives considered

- **`enabled { … }` blocks or a relation method** — why not: it must be placed where the N+1 is, which is the thing nobody knows.
- **Observe first, enable per finding** — why not: that is Bullet plus a backlog.
- **Risky tricks behind flags** — why not: a flag few people set is code few people test. An unfinished trick stays unreleased instead.

## Consequences

- Easier: one line to install, one behaviour to test and support.
- Harder: every trick must be right for every app on the day it ships. This puts the weight on [002](002-results-never-change.md) and on the [oracles](../idea/13-testing.md).
- Revisit when: a trick proves right for most apps and unfixably wrong for a known class of them.
