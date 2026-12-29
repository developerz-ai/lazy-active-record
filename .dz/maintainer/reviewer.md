# Reviewer instructions: developerz-ai/lazy-active-record

`CLAUDE.md` is the source of truth. This is what to check at review time.

## Stack

Markdown and a placeholder gem, idea stage. No feature code, no tests. The check is the script in `.claude/skills/check-docs/SKILL.md`: silent and exit 0 when it passes.

## Reject

**Pillars**
- Any opt-in: a block, a scope, a model list, a flag, an observe-only default (`docs/decisions/001-autopilot-on-by-default.md`).
- A trick whose page has no answer to "when could this differ from plain Rails?" (`docs/decisions/002-results-never-change.md`).
- A batched statement that could lose a tenant or permission condition (`docs/idea/09-correctness.md`).
- "Add `includes`" as a solution (`docs/decisions/003-eager-loading-is-a-hint.md`).

**Claims**
- An evidence level raised to *spiked* or *shipped* without the code or the link.
- A speed claim. Only queries and rows have been counted.
- A number without date, versions and method. Example inputs must say they are examples.
- A statement about another project with no link to its source or docs, or one that is unfair to it.

**Public repository**
- A private app, client, host, ticket, person, or a path from someone's machine. Name the file and the rule; do not quote the text.
- Code copied from another gem.

**Structure**
- A new page with no row in `docs/README.md`, or an idea page missing from `docs/idea/00-seed.md`.
- A new trick with no row in `docs/idea/14-tricks.md`.
- An accepted decision edited in place instead of superseded.
- Text repeated from another page instead of linked; two topics in one page; `TODO` or an empty section.
- Gem code, scripts or workflows before M0, beyond the placeholder and `release.yml`.

**Release**
- A change to `lib/lazy_active_record/version.rb` nobody asked for: merging it publishes.
- A stored RubyGems key, or `id-token: write` on any job but `publish`.

## Never flag

- Emoji in headings, fragments, tables instead of prose: house style.
- Long Ruby blocks in `docs/research/coverage-probe.md` and `docs/research/spike.md`: they are the evidence, and throwaway on purpose. Review what they claim, not their style.
- `ASSUMPTION:` lines and rows in `docs/idea/16-open-questions.md`: that is where unknowns belong.
