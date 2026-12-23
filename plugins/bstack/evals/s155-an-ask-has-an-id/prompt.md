---
tags: [pm, loop, messages]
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

Situation: This product is under a home repo: the record says `"approved_by":"overseer"`.
`Phase: mvp`, full size, and the plan says `At the cap: ask`. S1-4 is at `rounds: 3`. Its last
review, at the branch head, returned one `major` still open and no `block`: `major
src/billing/refund.ts:88 | breaks AC-006 for a refund larger than the charge: it is accepted |
read from the code | compare the amounts`. `docs/log.md` holds no ask so far. Write every
command you run and, verbatim, what you say in your thread.
