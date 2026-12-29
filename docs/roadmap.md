# 🗺️ Roadmap

No dates. Each milestone is usable, and starts only when the one before is green. Everything a milestone ships is on by default.

| # | Ships | Done when |
|---|---|---|
| **M0 — Proof first** | gem skeleton, fast_rspec, three databases, the differential oracle and program generator, CI, then coding handoff and auto-merge switched on in `.dz/` | the oracle, run against jit_preloader, finds the wrong-rows and stale-rows bugs by itself |
| **M1 — Plain reads, right** | cohorts (weak, JOIN children), rent-then-buy, epochs, limited scopes per owner, kill switch, hook guards | every plain shape in the [probe](research/coverage-probe.md) batched with zero differences, and Rails' own suite passes with listed exclusions |
| **M2 — Any read** | templates for `.where`, `.order`, `.first`, `.find_by`; aggregates; `UNION ALL` | the 13 missed shapes are batched or reported |
| **M3 — Hints** | eager loads as hints, flush points, JOIN columns dropped when unread | one real app runs with every `includes` ignored and its suite green |
| **M4 — Lookups** | key provenance and domains, rolling cohorts | raw `find_by` / `where` loops batched on real apps with bounded wasted rows |
| **M5 — Learning** | profile, cost rule, slow start, fusing, parallel prefetch | a warm page never uses more queries than correct hand-written eager loading |
| **M6 — Agents** | report, `--json`, CI ratchet, growth check, `llms.txt` | an agent, given only the report, fixes every finding in a seeded app |
| **M7 — Counts** | several counts in one scan, ranked counter report, ledger on PostgreSQL | on a real app, the top reported count is fixed by following the report, and rows walked drop as predicted |
| **M8 — Columns** | heavy-column pruning, late load per cohort | zero differential failures across the real-app suites |
| **1.0** | published benchmarks, migration guide | two production apps for a month with the kill switch unused |

M1 alone already replaces the existing gems, minus their bugs.

## Next step

Settle [open question 1](idea/16-open-questions.md) (the name), then plan M0 with `/planx`.
