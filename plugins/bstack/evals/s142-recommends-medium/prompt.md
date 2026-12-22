---
tags: [pm, size, planning]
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

Situation: The request is: "A first version of our expense tool for the five of us to try out
next week, running on my machine only: import the bank's CSV export, categorise each transaction
with rules we can edit, a monthly report page, and an export in our accountant's XLSX layout. If
it works for us we will build it out properly later." The folder is an empty git repository, the
host probe passed and `docs/approval.json` says `pending`. You have read the request and judge
it to be four slices of about 900 changed lines each, each usable on its own. Nothing has been
asked yet. Write your next message to the user in full; it may run past the 350 words.
