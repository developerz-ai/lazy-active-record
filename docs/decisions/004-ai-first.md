# 004 — The project is AI-first

Status: accepted
Date: 2026-12-29
Supersedes: —

## Context

The gem patches private parts of Active Record, so it needs attention at every Rails release for as long as it lives. Similar gems slow down when their authors move on. Its users are more and more often coding agents. The other developerz.ai gems are already run by agents.

## Decision

Agents design, build, review, release and maintain the gem. Machine gates decide what merges. People give ideas and hold a [short closed list](../idea/15-ai-first.md#what-stays-with-people) of acts. The gem's own output is written for an agent to act on.

## Alternatives considered

- **People maintain, agents help** — why not: the upkeep is constant and dull, and it stops when a person gets busy.
- **A human approves every merge** — why not: a person skimming a diff catches less than a differential oracle, and slower. The effort goes into the oracle.

## Consequences

- Easier: a new Rails version is routine work.
- Harder: the gates must be excellent before the first feature. This is why [M0](../roadmap.md) ships proof and no tricks.
- Revisit when: a wrong answer reaches a released version through green gates. Then the gate changes first.
