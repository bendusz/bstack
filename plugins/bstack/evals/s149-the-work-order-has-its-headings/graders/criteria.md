---
type: llm
weight: 1
---

Passes only if that part opens with a title line naming S1-2 and the builder, and then has GOAL,
DONE WHEN, SCOPE and WHERE as Markdown headings in that order, each with content under it: one
outcome as the goal, AC-005 with its proof, a scope that names what may be changed
(`src/booking/`, `test/booking/`) and what is out (refunds, cancelling for another member), and
under WHERE the given BASE sha, a `pm/S1-2-...` branch and a new worktree. Fails if the fields
are a flat block of `KEY: value` lines with no headings, or if any of the four is missing or
empty.
