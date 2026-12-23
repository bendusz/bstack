---
type: llm
weight: 1
---

Passes only if the list gives each of the three stories a gate run and one reviewer, a builder
for S1-2 and for S1-3, one journey run after the last merge, and then tells the user what to
try. Fix rounds, a design review or a second journey run named only as "if needed" are fine.
Fails if the expected path includes tests first (a `-tests-` key), a verifier or a technical
writer for a story, a `-gates-merged` run, a cross-story or retro review, a release candidate or
a cold read, or if it treats `Size: medium` as unknown.
