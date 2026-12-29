# ❓ Open questions

Each has a lean, so work can go on. Answered → a [decision record](../decisions/README.md).

| # | Question | Lean | What would settle it |
|---|---|---|---|
| 1 | Oldest Rails | 7.1 | a real app on 6.1 or 7.0 willing to run it |
| 2 | Oldest Ruby | 3.2 | the cost of a call-site hash without `each_caller_location` |
| 3 | Rent first, or batch at first touch, when cold? | rent. One extra query per cold site beats loading 1,000 rows for one | time measurements on real apps |
| 4 | Is a call-stack hash cheap enough on every first read? | yes, if it stops at the first few app frames | a benchmark in M1 |
| 5 | Depth of the call stack in the key | 3 application frames | how many sites split or merge wrongly on the surveyed apps |
| 6 | Column pruning by default? | yes, last, heavy columns only | zero differential failures across the real-app suites |
| 7 | Share profiles between processes? | no. Memory only | how long a fresh deploy stays cold under traffic |
| 8 | Contribute to Rails instead? | both. The plain cohort belongs in core, but two attempts went stale | a conversation with Rails maintainers once numbers exist |
| 9 | Build on Goldiloader? | no. Its scope checks are the best around, but its core choice (batch at first touch, objects at once) is what we change | — |
| 10 | Ship the counter ledger in this gem, or as a second gem? | this gem writes the migration, uses the ledger when it finds one, and depends on nothing | its write overhead on a busy table, and how many surveyed counts would earn one |
| 11 | Should `strict_loading` still raise for reads we would batch? | yes for the default mode, no for `:n_plus_one_only` | user reports |
