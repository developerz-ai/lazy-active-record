# 003 — Hand-written eager loading is a hint

Status: accepted
Date: 2026-12-29
Supersedes: —

## Context

Old apps hold hundreds of `includes`, `preload` and `eager_load` calls: 557 in six [surveyed apps](../research/legacy-evidence.md). Some are vital, some load data nobody reads, and telling them apart costs a review each. If autopilot obeyed them, overfetching would survive it.

## Decision

An eager load that no condition or order refers to does not run up front. It loads, for all owners, on first read, or at a [flush point](../idea/06-eager-loading-as-hints.md#flush-points). An eager load used as a filter keeps its JOIN.

## Alternatives considered

- **Obey them** — why not: unread ones keep costing, and people keep arguing about them.
- **Ignore them completely** — why not: they carry intent ("everyone, as of now") that saves a query and protects against writes.
- **A tool that rewrites the code** — why not: a one-time cleanup of something that grows back. Still offered as a report.

## Consequences

- Easier: wrong, missing and outdated eager loads all behave the same.
- Harder: `includes` no longer means "now" by itself, so flush points must be complete.
- Revisit when: a flush point turns up that we cannot observe.
