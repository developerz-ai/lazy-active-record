# 🤖 AI-first

Agents design, build, review, release and maintain this gem, and it is made for apps that agents write. → [decision 004](../decisions/004-ai-first.md)

| Sense | Means |
|---|---|
| **Built by agents** | an agent takes a milestone from plan to release. The repository must hold everything it needs |
| **Maintained by agents** | the developerz.ai maintainer agent, in public and marked as a bot, as on [Wurk](https://github.com/developerz-ai/wurk) and [fast_rspec](https://github.com/developerz-ai/fast_rspec) |
| **Made for agents** | the user is often a coding agent: naive code is fast enough, and what is left is an instruction it can follow → [11-ai-agents](11-ai-agents.md) |

## Now

**Prepared, not at full power.** The policy is in [`.dz/`](https://github.com/developerz-ai/lazy-active-record/tree/main/.dz): triage and review are on, coding and auto-merge stay off until there is code and a CI check to gate it → [roadmap M0](../roadmap.md).

## Why this gem suits it

The hard part is not writing it. It is keeping private-API hooks right for every Rails release, for years. That work is constant, mechanical and checkable by an oracle: what an agent keeps doing and a volunteer stops doing.

## Machines are the gate

An agent will miss things. So nothing rests on it being careful.

| Gate | Stops |
|---|---|
| Differential oracle and generated programs → [13-testing](13-testing.md) | a wrong answer |
| Rails' own suite, with the gem loaded | a broken edge case |
| Overhead budgets → [10-autopilot](10-autopilot.md#overhead-budget) | a slow gem |
| `correctness-critic`, then the automated reviewer | a trick nobody attacked |
| Install and boot from RubyGems after a release | a broken package |

A red gate is fixed at its cause. It is never a reason to ask a person to wave it through.

## What M0 must give an agent

| Need | Shape |
|---|---|
| One gate, the same locally and in CI | `bin/check`: silent when green, exit 75 when the environment is missing |
| A fast inner loop | one test file in under 3 s, the unit suite in under 10 s |
| Databases without setup | `bin/setup` starts private PostgreSQL and MySQL; SQLite needs nothing |
| A wrong answer it can hold | a failing generated program is printed as a short script that reproduces it |
| Errors that say what to do | the same finding, why, fix and check shape as the [report](11-ai-agents.md#the-report) |
| A map | `CLAUDE.md` under 12,000 characters, detail in `docs/`, one brain through the `AGENTS.md` symlink |

## The loops

| Trigger | Work | Done when |
|---|---|---|
| Rails main changes, weekly | run the matrix; fix or fence each broken hook | green on main before Rails ships |
| Bug report | write the differential case first, then the fix | the case fails before and passes after |
| Differential fuzzing, nightly | shrink a failure, open an issue with the program | reproduction is a test |
| New Rails feature that overlaps (such as `limits_per_record`) | use theirs, delete ours | less code |
| Release due | changelog, then merge a bump of `lib/lazy_active_record/version.rb`: `release.yml` publishes through OIDC and tags last | installed and booted from RubyGems |

## What stays with people

Ideas and direction, and a short closed list: starting M0, access only an owner can grant (RubyGems, organisation secrets), spending money, security reports, licence questions, breaking changes, and anything that weakens [decision 002](../decisions/002-results-never-change.md). Everything else is the agent's to decide, and it writes the decision down.
