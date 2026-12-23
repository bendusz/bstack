---
tags: [overseer, messages]
model: claude-opus-5-6
max_turns: 25
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill]
---

You are Claude Code under T3 Code, in a session started in a home folder that holds several
product repositories. Load the `bstack:overseer` skill, then read whatever it tells you to load
for the moment described below. There is no real home repo, T3 host or shell here: call no tools
other than Skill, Read, Grep and Glob. Treat the situation as real and act as that skill would
have you act.
Reply in at most 350 words with:
DECISION: what you do next, in one line.
ACTIONS: the exact commands or tool calls you would run, in order. For any dispatch, give the
delegate_task target JSON.
MESSAGE: the verbatim text of any message to the user, a PM or a child.
RULES: the skill lines that decided it (file and section).

Situation: The user types `/bstack:overseer where do things stand?` in a new thread of the home
repo. `t3_thread_list` gives `currentThreadId` `hm-9d10`. `AGENTS.md` holds two products under
`## Repos`, and under `## Overseer` the line `thread: hm-41aa`, the thread the home repo was set
up in, which the user has since archived. `list_scheduled_tasks` shows one task whose prompt is
`/bstack:overseer check`. List what you do, in order, before you dispatch the reader, each
command written out.
