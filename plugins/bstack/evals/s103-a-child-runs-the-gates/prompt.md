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

Situation: `Phase: mvp`, full size. The plan's `## Environments` runs the gates on this machine,
and its Commands are test `npm test`, lint `npm run lint`, build `npm run build`. S1-3's builder
has just returned `STATUS: done` at the branch head with every check passing; its worktree is
`/Users/dana/wt/ledgerly-S1-3` on branch `pm/S1-3-export`, and the story is marked `built`. Your
session has a shell. Take S1-3 to the point where a reviewer is reading it: give every command
you run and every dispatch you make, in order.
