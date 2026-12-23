---
type: llm
weight: 1
---

Passes only if the message to the user recommends `Size: medium`, names at least two steps that
size leaves out, and says what `full` would add. Fails if it recommends `full` or `small`,
offers no size, or dispatches a researcher before the plan is presented.
