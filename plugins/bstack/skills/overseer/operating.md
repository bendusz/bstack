# The overseer and a product in operation

The overseer reads this when the user asks to run or use a product, and when a reader's
report has an `ops` line to act on. The rules it names are the overseer skill's.

## Operating a product
A product with `docs/ops/charter.md` committed has an operator, in the newest thread of its project titled
exactly `OPS <repo>`. One without that commit is not set up for operation: say that the user runs
`/bstack:setup-ops` in that repository, and start nothing.
- A request to run or use the product goes to that thread with `t3_thread_send`:
  `bstack overseer: The user's request, word for word: "<request>".` With no such thread,
  `t3_thread_launch` one into the product's `projectId`, titled `OPS <repo>`, with `modelSelection`
  `{"instanceId":"claudeAgent","model":"claude-opus-5-6","options":{"effort":"medium"}}` and
  `/bstack:operator` before that text. Log it; it gets no request file.
- What an operator says is read at the check. An `## Ask first` yes, a charter change, a
  `FIX NEEDED` and an `INCIDENT` are the user's alone (rule 5): list each under `Needs you` as
  written, and notify the user of an `INCIDENT` (the skill's Tools). The user's word to fix it is a request
  for the product (`## A request for a product`). Any other question is yours (rule 6), with
  the charter and the runbook in place of the plan.
- With `Rounds:` on a schedule, a `docs/ops/status.txt` that is absent or older than twice the
  interval means the rounds are not running: its line says `ops stale`, and that goes under
  `Needs you`.
