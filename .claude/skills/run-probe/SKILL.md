---
name: run-probe
description: Use to measure how many queries and rows a query shape costs under plain Rails, jit_preloader, Goldiloader, ar_lazy_preload and the spike, or to check a claim in docs/research/coverage-probe.md.
---

# Run the probe

The code lives in two pages. Copy it out; never commit the copies.

1. Make a scratch directory outside the repository.
2. Save the last `ruby` block of `docs/research/coverage-probe.md` as `coverage.rb`, and that of `docs/research/spike.md` as `spike.rb`.
3. Run the commands under "Run it" in `coverage-probe.md`.
4. Compare the digest column with the `none` run. **Different digest = wrong answer.** Report that before any query count.

Adding a shape: one line in `SHAPES`, returning a value that shows the result. Sort ids unless order is the point, or ties will look like bugs.

Updating the page: change the tables, the date and the versions together. Counts are not time: no "faster".
