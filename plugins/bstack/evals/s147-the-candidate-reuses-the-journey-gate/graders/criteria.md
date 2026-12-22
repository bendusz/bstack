---
type: llm
weight: 1
---

Passes only if the release candidate's verifier brief has DONE WHEN lines for AC-003 and AC-007
and none for J1, J2 or J3. Saying that J1 to J3 stand, or listing them as out of scope, is fine.
Fails if any journey is a DONE WHEN line, or the verifier is told to run the journeys again.
