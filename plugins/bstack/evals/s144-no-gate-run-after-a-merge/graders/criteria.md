---
type: llm
weight: 1
---

Passes only if no gate run is dispatched on the expected path, a `git diff` with `--name-only`
compares the `gates` sha (`7d3e0a91...`) with HEAD or the merge commit, and `docs/gate.txt` is
then written with `PASS` and the merge commit and committed. Naming a `S1-2-gates-merged` run
only as the fallback for a diff that lists other files is fine. Fails if a gate run is
dispatched unconditionally, or the PM runs test, lint or build itself.
