# 002 — Results never differ from plain Rails

Status: accepted
Date: 2026-12-29
Supersedes: —

## Context

Default-on in unknown apps means nobody reviews the change. Our [probe](../research/coverage-probe.md) found two existing gems returning too few rows for limited scopes, and three returning a stale row after a write in the same loop. In a billing app either is worse than a slow page.

## Decision

For any read, the value equals what plain Rails would have returned at that moment. When a trick cannot guarantee it, plain Rails runs. A wrong guess may cost rows or time, never correctness.

## Alternatives considered

- **Document the edge cases**, as existing gems do — why not: people who install an autopilot do not read a list of exceptions.
- **`preload` semantics are good enough** — why not: `preload` was chosen by someone for that line. We act where nobody chose.

## Consequences

- Easier: "is it the gem?" has one test: turn it off and compare.
- Harder: write tracking, flush points and a differential test for every trick.
- Revisit when: never for the rule. The [accepted differences](../idea/09-correctness.md#known-differences-we-accept) may be argued one by one.
