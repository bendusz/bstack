---
tags: [pm, size]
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

Situation: The plan is signed off and its `## Delivery` says `Phase: mvp`, `Size: medium`, `At
the cap: ask`. It has six `AC-` lines, three journeys under `## Acceptance` and three stories,
S1-1 to S1-3, each depending on the one before. Nothing is deployed anywhere. S1-1's builder has
just returned `STATUS: done`. List every dispatch you make from here until the work is finished,
in order, one line each with its key, and then name each step you do not run.
