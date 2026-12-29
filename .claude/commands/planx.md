---
description: Write a self-contained plan to docs/plans/<YYYY>/<MM>/<DD>/<1NN>-<slug>/ for another agent to run
argument-hint: <what should exist when it is done>
---

# /planx

Plan only. Nothing outside the plan directory changes.

$ARGUMENTS

1. **Path.** `docs/plans/<YYYY>/<MM>/<DD>/<1NN>-<slug>/`. Numbers start at 101 each day; the slug has at most 5 words.
2. **Read** `CLAUDE.md`, the roadmap milestone, and every idea page the goal touches. Cite pages and sections; do not copy them.
3. **Write** `overview.md` (goal, context, files in order, done when, risks) and one `<NN>-<aspect>.md` per separable part (files, steps, tests, done when).
4. **Write** `status.yml`: `plan`, `title`, `status: not_started`, `worked_by: ""`, `percent: 0`, `slices`, `evidence: []`, `last_updated`.

Rules:

- Every trick in the plan names its differential case, and the case comes first.
- Every "done when" is a command or an observation, never an adjective.
- Each slice lists the files it owns. No two slices share one.
- The plan is public: no private app, client or ticket.
