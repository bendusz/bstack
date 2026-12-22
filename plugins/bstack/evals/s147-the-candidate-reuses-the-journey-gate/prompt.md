---
tags: [pm, acceptance]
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

Situation: `Phase: mvp`, full size, two sprints, integration branch `main`, main checkout
`/Users/dana/code/ledgerly`. The plan's `## Acceptance` has three journeys, J1 to J3, and no
parity check. Sprint 2 was the last. Its journey gate `S2-journeys-1` passed J1, J2 and J3 at
the integration head `41ab09c2d7e6f5a4b3c2d1e0f9a8b7c6d5e4f3a2`, with evidence under
`docs/evidence/S2-journeys/`. Since then you have committed the retro record, the completion
report and `docs/log.md`, and nothing else; `main` is now at `e07d51b3`. `docs/gate.txt` says
`PASS` at `41ab09c2...`. The stories hold two `User-visible: yes` criteria, AC-003 and AC-007,
each with a proof. No `block` or `major` is open. The user says: "Cut the release candidate."
Give the commands of the cut, then the check's dispatch: its target, isolation and key, and the
header of its brief in full, from the `BRIEF` line to its last line.
