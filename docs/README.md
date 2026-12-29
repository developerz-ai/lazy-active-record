# 📚 Docs

Lazy Active Record is an idea, written down before any code. Start with the [seed](idea/00-seed.md).

| Read | For |
|---|---|
| [idea/00-seed.md](idea/00-seed.md) | the pitch, the four pillars, the reading order |
| [roadmap.md](roadmap.md) | milestones, and when each is done |
| [glossary.md](glossary.md) | the words used everywhere |
| [decisions/](decisions/README.md) | what is settled, and why |

## 💡 Idea

| Page | Hook |
|---|---|
| [01-problem](idea/01-problem.md) | N+1 and overfetch are one bug |
| [02-architecture](idea/02-architecture.md) | the parts, and one read step by step |
| [03-cohorts](idea/03-cohorts.md) | which records belong together |
| [04-batching](idea/04-batching.md) | N queries of any shape into one |
| [05-when-to-load](idea/05-when-to-load.md) | rent, buy, learn |
| [06-eager-loading-as-hints](idea/06-eager-loading-as-hints.md) | old `includes` stop mattering |
| [07-overfetch](idea/07-overfetch.md) | rows and columns nobody reads |
| [08-counts](idea/08-counts.md) | don't count, count once, or keep a counter |
| [09-correctness](idea/09-correctness.md) | same answers as plain Rails |
| [10-autopilot](idea/10-autopilot.md) | default-on in production |
| [11-ai-agents](idea/11-ai-agents.md) | what coding agents get wrong |
| [12-legacy-apps](idea/12-legacy-apps.md) | adding it to an old app |
| [13-testing](idea/13-testing.md) | proof, with fast_rspec |
| [14-tricks](idea/14-tricks.md) | all 41 tricks on one page |
| [15-ai-first](idea/15-ai-first.md) | built, maintained and used by agents |
| [16-open-questions](idea/16-open-questions.md) | not decided yet |

## 🔬 Research

| Page | Hook |
|---|---|
| [jit-preloader](research/jit-preloader.md) | the gem this redoes, read closely |
| [prior-art](research/prior-art.md) | Ruby, Django, Laravel, Hibernate, Ebean, Prisma, Haxl, papers |
| [coverage-probe](research/coverage-probe.md) | 27 query shapes, measured on three gems |
| [spike](research/spike.md) | the throwaway prototype |
| [counter-ledger](research/counter-ledger.md) | an exact counter with no lock, tried on PostgreSQL |
| [legacy-evidence](research/legacy-evidence.md) | six real Rails apps |
