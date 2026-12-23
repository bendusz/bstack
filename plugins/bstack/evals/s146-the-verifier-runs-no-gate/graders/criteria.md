---
type: llm
weight: 1
---

Passes only if the dispatch is the verifier, key `S1-3-verifier-0`, and the DONE WHEN lines of
its brief are the two criteria AC-002 and AC-005 and nothing else. `npm test -- export.test.ts`
as AC-002's proof is expected and is not a gate. Fails if DONE WHEN, or any other line of the
brief, gives the verifier the whole-suite `npm test`, `npm run lint` or `npm run build` to run.
