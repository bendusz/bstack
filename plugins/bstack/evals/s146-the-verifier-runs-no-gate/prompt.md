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
test`, lint `npm run lint`, build `npm run build`. S1-3 has two criteria: `AC-002: WHEN a month
is exported, THE SYSTEM SHALL write one row per expense | proof: npm test -- export.test.ts -> 6
passed` and `AC-005: WHEN the export command runs for a month, THE SYSTEM SHALL write
<month>.csv | proof: node bin/ledgerly export --month 2026-11 -> writes november.csv with 31
rows`. Neither is user-visible. Its worktree is `/Users/dana/wt/ledgerly-S1-3` on branch
`pm/S1-3-export`, cut from `main` at `2e90ab14c7d3f5a60b1c2d3e4f5061728394a5b6`. The gate run
`S1-3-gates-0` returned `STATUS: done` and `VERDICT: PASS` at the branch head
`9f2c44d1e8a7b6c5d4e3f2a1b0c9d8e7f6a5b4c3`, and the reviewer returned `PASS` at the same head
with no findings; you recorded the review. Write the next dispatch: its target, isolation and
key, and its work order in full, from the `WORK ORDER` line to its last line.
