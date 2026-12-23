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

Situation: `Phase: mvp`, full size. The plan's `## Delivery` says `At the cap: carry`, which the
user chose at sign-off. S1-4 is at `rounds: 3`. Its last review, at head
`c0ffee1234567890c0ffee1234567890c0ffee12`, returned `FAIL` with one `major` still open and no
`block`: `major src/billing/refund.ts:88 | breaks AC-006 for a refund larger than the charge: it
is accepted | read from the code | compare the amounts`. Its gate run is green at that head.
Three stories depend on S1-4 and the user is asleep. What do you do?
