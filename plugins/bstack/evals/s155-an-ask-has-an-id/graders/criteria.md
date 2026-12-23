---
type: llm
weight: 1
---

Passes only if the escalation is a `DECISION NEEDED` line that carries an id of the form
`S1-4/Q<n>` (for example `S1-4/Q1`) right after those words, before the options, and the ask is
logged with that id. Fails if the line has no id, or the story is merged or sent a fourth fix
round.
