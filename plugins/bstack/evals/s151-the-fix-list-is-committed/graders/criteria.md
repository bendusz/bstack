---
type: llm
weight: 1
---

Passes only if the story file's `## Execution` section, in a commit made before the message goes
to the builder, holds both Fix items as lines with their ids (F1 and F2) under a line that names
the round, together with `rounds` 1 and the status `fixing`. Fails if the Fix list appears only
in the message to the builder, or is committed only after the send.
