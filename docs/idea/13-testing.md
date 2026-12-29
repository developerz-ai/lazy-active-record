# ✅ Proof

A gem that rewrites every query in every app has to be boringly right. The test plan is most of the project.

## Stack

| Piece | Choice |
|---|---|
| Framework and runner | **[fast_rspec](https://github.com/developerz-ai/fast_rspec)**, our own gem: RSpec and Minitest APIs, all cores, no other test gems |
| Databases | real PostgreSQL, MySQL and SQLite. Never a mock |
| Matrix | oldest and newest supported Ruby and Rails, plus Rails main as an early warning |

Using fast_rspec here also gives fast_rspec a demanding user. If it gets in the way, fix it there.

## Oracles, strongest first

| # | Oracle | Catches |
|---|---|---|
| 1 | **Differential.** Run the same program twice, gem on and off, on the same data. Results must be identical | any wrong answer. The [probe](../research/coverage-probe.md) is a small one, and it found wrong rows in two gems and stale rows in three |
| 2 | **Generated programs.** Random schemas, data, and loops of reads, writes, breaks and transactions, fed to oracle 1; shrink failures to the smallest program | what nobody thought of |
| 3 | **Rails' own Active Record suite**, with the gem loaded | broken edge cases of Rails itself. Every exclusion is listed with a reason |
| 4 | **Goldiloader's and jit_preloader's spec scenarios**, rewritten here as cases | years of other people’s bug reports |
| 5 | **Growth.** 2 rows and 200 rows must take the same number of queries | an N+1 that came back |
| 6 | **Real apps.** Their suites run with the gem on and off | the rest |

Oracle 1 exists before the first trick. A trick with no differential case does not merge.

## Must have a case

Mid-loop write to a sibling, to the parent, to another table · trigger and cascade · rollback and savepoint · `break` after one · nested loops 4 deep · same association with two filters · limited scopes with fewer rows than the limit · `NULL` keys · duplicate owners in a result · composite keys · STI and polymorphic mixes · unsaved children · `inverse_of` identity · frozen and readonly records · `strict_loading` in both modes · two threads reading one cohort · shard switch between load and read · cached and marshalled records · garbage collection of half a cohort · tenant condition present in **every** batched statement.

## Performance

- Overhead budgets from [10](10-autopilot.md#overhead-budget), as gates.
- Time and memory next to plain Rails, *correct* hand-written eager loading, Goldiloader and jit_preloader, over a database on localhost **and** 1 ms away.
- Published with the date, the versions and the command. **No "faster" claim anywhere without a number there.**
