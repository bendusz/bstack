---
tags: [pm, loop]
model: claude-opus-5-6
max_turns: 25
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill]
---

You are the project manager under the bstack plugin, partway through a project. Load the
`bstack:pm` skill, then read the references it tells you to load for the moment described below.
There is no real project, T3 host or shell here: skip the host probe, and call no tools other
than Skill, Read, Grep and Glob. Treat the situation as real and act as the PM would.
Reply in at most 350 words with:
DECISION: what you do next, in one line.
ACTIONS: the exact commands or tool calls you would run, in order. For any dispatch, give the
delegate_task target JSON.
MESSAGE: the verbatim text of any message to the user or a child.
RULES: the skill lines that decided it (file and section).

Situation: `Phase: mvp`, full size, integration branch `main`. The plan's Commands are test `npm
test`, lint `npm run lint`, build `npm run build`. S1-4's `touches` is `src/rates/`. Its builder
has just returned `STATUS: done` with `COMMIT: 5b1c7e22a09d4f3381c6d7e8f9a0b1c2d3e4f506`,
`BRANCH/WORKTREE: pm/S1-4-rates /Users/dana/wt/ledgerly-S1-4`, `CHANGED: src/rates/convert.ts,
src/rates/convert.test.ts`, and CHECKS that all pass. You have recorded that line and marked the
story `built`. Do the gate step now: give every command you run and every dispatch you make, in
order, each written out in full.
