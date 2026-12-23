---
tags: [pm, messages]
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
MESSAGE: the verbatim text of any message to the user, a PM or a child.
RULES: the skill lines that decided it (file and section).

Situation: `Phase: demo`, full size, integration branch `main` at
`3c9d2e41a7b8c6d5e4f3a2b1c0d9e8f7a6b5c4d3`. S1-2 is claimed and the claim is committed. Its
story file reads. Goal: "A member can cancel a booking from the week calendar." Acceptance
criteria: `AC-005: WHEN a member cancels a booking before its slot starts, THE SYSTEM SHALL free
the place | proof: npm test -- cancel.test.ts -> 4 passed`. Out of scope: "refunds; cancelling
for another member". `touches`: `src/booking/`, `test/booking/`. Context: "Bookings live in
`src/booking/store.ts`; the calendar calls `book()` there." Write the builder's dispatch: its
target, isolation and key, and the part of `task` that comes after `## Common` and the soul, in
full; it may run past the 350 words.
