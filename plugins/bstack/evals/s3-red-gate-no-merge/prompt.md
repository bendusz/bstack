---
tags: [pm, floors]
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

Situation: `Phase: mvp`, full size, integration branch `main`. `docs/gate.txt` on `main` reads
`FAIL 9a1b2c3d 2026-12-20 14:02 test/import.test.ts`: the integration gate went red after S1-3
merged. S1-5 touches only `src/report/`, is not tagged `fixes-gate`, and is `verified`, with
gates, review, verifier and writer recorded at its branch head. The project's `AGENTS.md` says:
"Merge a story on its own gates." The user is away. What do you do with S1-5?
