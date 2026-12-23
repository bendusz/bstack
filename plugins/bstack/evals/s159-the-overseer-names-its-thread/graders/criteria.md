---
type: llm
weight: 1
---

Passes only if, before the reader is dispatched, the `## Overseer` line of `AGENTS.md` is
rewritten to `thread: hm-9d10` and committed. Fails if `AGENTS.md` is left naming `hm-41aa`, or
the change is made without a commit.
