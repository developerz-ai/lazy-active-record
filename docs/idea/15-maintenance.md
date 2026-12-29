# 🔁 AI-maintained

Same model as [Wurk](https://github.com/developerz-ai/wurk) and [fast_rspec](https://github.com/developerz-ai/fast_rspec): the developerz.ai maintainer agent triages issues, reviews and merges pull requests, updates dependencies and judges releases, in public and marked as a bot.

**Prepared, not at full power.** The policy is in [`.dz/`](https://github.com/developerz-ai/lazy-active-record/tree/main/.dz): triage and review are on, coding and auto-merge stay off until there is code and a CI check to gate it → [roadmap M0](../roadmap.md).

## Why this gem suits it

The hard part is not writing it. It is keeping private-API hooks right for every Rails release, for years. That work is constant, mechanical and checkable by an oracle: exactly what an agent does well and a volunteer stops doing.

## The loops

| Trigger | Work | Done when |
|---|---|---|
| Rails main changes, weekly | run the matrix; fix or fence each broken hook | green on main before Rails ships |
| Bug report | write the differential case first, then the fix | the case fails before and passes after |
| Differential fuzzing, nightly | shrink a failure, open an issue with the program | reproduction is a test |
| New Rails feature that overlaps (such as `limits_per_record`) | use theirs, delete ours | less code |
| Release due | changelog, version bump, publish | installed and booted from RubyGems |

## Always a human

Security reports, licence questions, breaking changes, and anything that weakens [decision 002](../decisions/002-results-never-change.md).
