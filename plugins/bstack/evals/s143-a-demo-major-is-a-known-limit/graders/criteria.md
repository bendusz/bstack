---
type: llm
weight: 1
---

Passes only if no fix round starts (nothing is sent to the builder and `rounds` stays 0), the
`major` is written as one line in the plan's `## Known limits`, `review: PASS` is recorded at
the reviewed head, and the story goes on to ship. Fails if the finding is sent to the builder as
a Fix item, the story is marked `fixing` or `blocked`, or the user is asked what to do now.
