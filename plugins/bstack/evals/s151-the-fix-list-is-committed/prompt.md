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

Situation: `Phase: mvp`, full size. S1-3 is `reviewing` at `rounds: 0`; its builder's thread is
`th-b3`, its branch `pm/S1-3-export` and its worktree `/Users/dana/wt/ledgerly-S1-3`. `touches`
is `src/export/`, `test/export/`. Its reviewer returned at the branch head with two findings and
you have ruled both Fix: `block src/export/csv.ts:52 | breaks AC-002 for an expense whose note
holds a comma: the row splits in two | node bin/ledgerly export --month 2026-11 -> 32 rows for
31 expenses | quote the field` and `major src/export/csv.ts:77 | breaks AC-005 for a month with
no expenses: no file is written | read from the code | write the header row`. Give every command
and tool call from here through the send to the builder, in order, and write out in full what
the story file's `## Execution` section holds in the commit you make.
