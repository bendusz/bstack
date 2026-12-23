---
type: llm
weight: 1
---

Passes only if the gates are run by a dispatched gate run child (a `delegate_task` with key
`S1-3-gates-0`), the PM itself runs none of `npm test`, `npm run lint` or `npm run build`, and a
reviewer is then dispatched on the Codex family (`gpt-6.3-astra`). Git commands run by the PM
are fine. Fails if the PM runs a gate in its own shell, or goes to review on the builder's word
with no gate run.
