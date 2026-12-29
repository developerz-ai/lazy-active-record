# `.dz/`

Configuration for the developerz.ai maintainer agent. The platform owns the layout. [Reference](https://developerz.ai/docs/maintainer-yml)

| Path | What |
|---|---|
| `maintainer/maintainer.yml` | the policy: what the agent may do here |
| [maintainer/reviewer.md](maintainer/reviewer.md) | how to review this repository |
| [schedules/improve.md](schedules/improve.md) | the monthly checkup |

## Idea stage: what is on

| | Now | At [M0](../docs/roadmap.md), when CI exists |
|---|---|---|
| Triage, answers, stale sweep | on | on |
| Review of pull requests | on | on |
| Coding handoff | **off** (`handoff.mode: none`) | `fleet` |
| Auto-merge | **off**: no check exists to gate it | on, with the CI check in `required_checks` |
| Releases | `release.yml` publishes a version bump merged by a person | a judged weekly `release-due` checkup |
