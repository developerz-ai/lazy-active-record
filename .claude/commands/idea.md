---
description: Take one trick or query shape from a sentence to a documented idea, or to a reasoned rejection
argument-hint: <the trick, query shape or bug, in plain words>
---

# /idea

$ARGUMENTS

1. **Look first.** Search `docs/idea/14-tricks.md` (including "Looked at, not taken"), `docs/decisions/` and `docs/idea/16-open-questions.md`. Already there → improve that page and stop. Rejected before → say what changed since, or stop.
2. **Show the problem.** The smallest Ruby loop, the SQL it runs today, and the SQL it should run.
3. **Prior art.** Give the `prior-art-scout` agent the mechanism, not the name.
4. **Attack it.** Give the `correctness-critic` agent the mechanism and the SQL. Each counterexample is answered by a rule, a fallback to plain Rails, or a rejection.
5. **Check the pillars** in `CLAUDE.md`. Needs a flag, a block or a user setting → rejected.
6. **Measure when cheap.** Add the shape to a scratch copy of the probe (skill `run-probe`). Spiked it → say so. Did not → the evidence level is `idea`.
7. **Write it.** The page that owns the topic, a row in `14-tricks.md`, and a decision record if it is a one-way door. Rejected → a row under "Looked at, not taken" with the reason.
8. Run the `check-docs` skill.

Finish with: what it fixes, what it costs, the worst counterexample, and its evidence level.
