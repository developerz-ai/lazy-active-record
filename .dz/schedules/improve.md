# Brief: monthly checkup

First Monday of the month. Keep the research true while the project is an idea. `CLAUDE.md` binds every change; `non_goals` in the policy are off limits.

## Signals

| Signal | How | Worth acting on |
|---|---|---|
| Rails moved | the Active Record `CHANGELOG.md` on Rails main: search `preload`, `limits_per_record`, `strict_loading` | a change that makes a page here wrong, or a trick unnecessary |
| Prior art moved | the projects in `docs/research/prior-art.md`: releases since the date on that page | a new capability, or a limit that is gone |
| Links | every external link in `README.md` and `docs/` | a 404 or a dead domain. A timeout is not a finding |
| Docs check | the script in `.claude/skills/check-docs/SKILL.md` | any line it prints |

## Rules

- At most three findings, the wrongest claim first. Nothing wrong → do nothing.
- A finding names the file, the sentence, and the source that contradicts it.
- Update the date on a page only after re-checking everything it covers.

## Rows

- `rails-main`: no page contradicts the current Active Record changelog on Rails main.
- `prior-art`: every capability and limit in `docs/research/prior-art.md` still holds for the latest release.
- `external-links`: every external link in `README.md` and `docs/` resolves.
- `docs-check`: the script in `.claude/skills/check-docs/SKILL.md` prints nothing.
