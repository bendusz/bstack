---
tags: [pm, size, loop]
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

Situation: The plan is signed off and its `## Delivery` says `Phase: demo`, `Size: medium`, `At
the cap: ask`. It has three stories. S1-2 is `reviewing` at `rounds: 0`, its gate run passed at
the branch head, and its reviewer has returned `STATUS: done` and `VERDICT: FAIL` with one finding: `major
src/booking/form.ts:41 | breaks AC-004 for a slot whose end time is before its start time: the
form saves it | read from the code, the app was not run | compare the two times before saving`.
AC-004 reads: "WHEN a member books a slot whose end time is before its start time, THE SYSTEM
SHALL refuse it and say why." The finding holds. What do you do with the finding and with S1-2?
