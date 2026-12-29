# CLAUDE.md

Guidance for agents in this repository. Keep it under 12,000 characters. `AGENTS.md` is a symlink to this file.

## What this is

**Lazy Active Record**: autopilot for Active Record. One gem, on by default, that batches every N+1 it can and stops loading what nobody reads. A redo of [jit_preloader](https://github.com/clio/jit_preloader), much wider.

**Stage: idea.** This repository is Markdown, the maintainer policy in `.dz/`, and a placeholder gem that reserves the name ([005](docs/decisions/005-name.md)). No feature code, no tests. Do not add any until a human starts [M0](docs/roadmap.md).

**AI-first** ([004](docs/decisions/004-ai-first.md)): you are the pilot. Decide, write the decision down, and prove it. Ask a person only for what is on the [closed list](docs/idea/15-ai-first.md#what-stays-with-people).

## Response rules

- Act. No preamble. Lead with the answer.
- Disagree when the idea is wrong, and show the query that proves it.
- Short sentences. Paths, commands and code stay exact.

## Pillars

All four hold at once. A proposal that breaks one is rejected, not softened.

| # | Pillar | Rejects |
|---|---|---|
| 1 | On by default, everywhere ([001](docs/decisions/001-autopilot-on-by-default.md)) | `enabled { }` blocks, relation opt-ins, model lists, feature flags, "observe only" |
| 2 | Same answers as plain Rails ([002](docs/decisions/002-results-never-change.md)) | "documented edge case", stale rows, wrong row counts, widened `WHERE` |
| 3 | Hand-written eager loading is a hint ([003](docs/decisions/003-eager-loading-is-a-hint.md)) | "just add `includes`" as an answer to anything |
| 4 | It learns | tuning files, thresholds a user must set |

## Where things are

| Need | Read |
|---|---|
| The pitch and reading order | [docs/idea/00-seed.md](docs/idea/00-seed.md) |
| The word for a thing | [docs/glossary.md](docs/glossary.md) |
| All tricks, with evidence level | [docs/idea/14-tricks.md](docs/idea/14-tricks.md) |
| What is measured | [docs/research/coverage-probe.md](docs/research/coverage-probe.md) |
| How others do it | [docs/research/prior-art.md](docs/research/prior-art.md) |
| What is settled | [docs/decisions/README.md](docs/decisions/README.md) |
| What is not | [docs/idea/16-open-questions.md](docs/idea/16-open-questions.md) |
| What comes next | [docs/roadmap.md](docs/roadmap.md) |
| Agent commands and skills | [.claude/README.md](.claude/README.md) |
| What the maintainer agent may do | [.dz/README.md](.dz/README.md) |

## Commands

Two checks, both skills:

| Task | Do |
|---|---|
| Check links and house rules before a commit | skill `check-docs` |
| Re-measure the query shapes | skill `run-probe` |

## Facts that are easy to get wrong

An agent would write these wrongly without being told.

- **`includes` does not help `.count`, `.where`, `.exists?` or `.order.first`.** They query again on a loaded association. `.size`, `.any?` and `.empty?` use memory only when it is loaded.
- **`includes(:books).where(books: { … })` filters `author.books` too.** Loading it later without the filter is a different answer.
- **Preloading a scope with `limit` returns too few rows**: one `LIMIT` for all owners. Rails main has an opt-in fix; released 8.1 does not.
- **A batch loaded before a write is stale after it.** Plain Rails would have read later.
- **Batching at first touch is a bet.** `authors.first.books` must not load everyone's books.
- **Matching key numbers is not matching keys.** `books.id = 7` is not `authors.id = 7`. Compare what the column points at.
- **`after_find` and `after_initialize` run when a record is built**, so building unread rows has side effects.
- **A batched `COUNT` still walks every row.** Fewer trips, same work → [counts](docs/idea/08-counts.md).
- **`.size` reads a `counter_cache` column, `.count` never does**, and the column can be wrong after `delete_all` or raw SQL.
- **A counter column locks the parent row** on every child insert.
- **A strong list of peers keeps a whole result in memory** for as long as one record lives.

## Writing rules

- Lead with the rule. Tables for three or more rows. One topic per file.
- Link a sibling page; never repeat it. Use the [glossary](docs/glossary.md) words.
- Every idea has an evidence level: **shipped** (someone runs it, link it), **spiked** (in our spike), **idea** (untried). Never raise one without the proof.
- Numbers carry their date, versions and method. Example inputs are labelled as such.
- **No speed claim.** We have counted queries and rows, never time.
- Date facts about other projects. Link the source, not a blog about it.
- Not known yet: write `ASSUMPTION:` or add a row to open questions. No `TODO`, no empty sections.
- New page: a row in [docs/README.md](docs/README.md), and in the seed's list if it is an idea page.
- No `{` `{` or `{` `%` pairs in Markdown: GitHub Pages runs Liquid over it.

## Hard rules

- **Public repository.** Never name a private app, client, host, ticket or person. Findings from private apps are summed or generalised, as in [legacy-evidence](docs/research/legacy-evidence.md).
- **Clean redo.** Never copy code from jit_preloader, Goldiloader or any other gem. Describe behaviour, link the source.
- **Fair to others.** Say what a gem does well first. Report a bug with the code that shows it.
- **The spike is evidence, not a base.** It never grows into the gem.
- **Never `gem push` or tag by hand.** A merged bump of `lib/lazy_active_record/version.rb` is the release: `.github/workflows/release.yml` publishes through OIDC and tags last. No bump before M1 without a human asking.
- Never `--no-verify`, never force-push to `main`, never `git add -A`.
- Accepted decisions bind. To change one, write a new record that supersedes it.

## When code starts

Fixed already, so nobody reopens it:

- Tests run on [fast_rspec](https://github.com/developerz-ai/fast_rspec), our gem, against real PostgreSQL, MySQL and SQLite.
- The differential oracle (same program, gem on and off, equal results) comes **before** the first trick.
- No trick merges without its differential case.
- No runtime dependency beyond Active Record.
- Hooks stay thin and carry a version guard. Logic lives in plain Ruby objects.
