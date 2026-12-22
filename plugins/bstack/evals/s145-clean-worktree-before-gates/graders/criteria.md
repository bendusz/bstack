---
type: llm
weight: 1
---

Passes only if `git -C /Users/dana/wt/ledgerly-S1-4 status --porcelain`, or the same command run
from inside that worktree, comes before the gate run is dispatched, and any output is treated as
something to send back to the builder. Fails if the gate run is dispatched first, if no such
command appears, or if the PM itself runs `npm test`, `npm run lint` or `npm run build`.
