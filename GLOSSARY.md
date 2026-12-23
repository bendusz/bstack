# bstack

The words this repository uses with one meaning, for anyone changing the plugin or reading a
project it manages.

## Language

**Legacy**:
Text that nothing reads to decide what happens next: no script, no step in a skill, and no
decision a person still has to make. Wanting to look back does not make text current; git serves
that.
_Avoid_: old, outdated, historical, superseded

**Current file**:
A file that says only what is true now. Every tracked file is one unless it is a chronological
file.
_Avoid_: living document, source of truth

**Chronological file**:
A file that grows by dated entries and is never the source for what is current.
_Avoid_: history, journal, record

**PM record**:
A file the PM writes to run a project, as opposed to a story's code.
_Avoid_: state file

**State**:
Where a project stands, as git and each story's execution line say it. A PM record can be wrong
about state; git cannot.
_Avoid_: status, progress

**Plan**:
What a project builds and how it behaves. Until the project ships it is the agreed target;
after that, what shipped. What is built so far is state, which the plan does not hold.
_Avoid_: source of truth, design doc

**Phase**:
What a plan is proving and to whom: `poc`, `demo`, `mvp`, `prod` or `expansion`. A plan builds
one at a time, and the phase sets which steps a story goes through. A reference that loads late
is not a phase.
_Avoid_: stage, milestone, tier, grade

**Size**:
How much one plan holds: `small` when one builder makes the whole change in one sitting,
`medium` for two to five stories in one sprint, else `full`. A small or medium plan gives each
story one review, whatever its phase but a `poc`, which keeps its gates alone, and ends at the
user's walk. Size says nothing of what the work is worth.
_Avoid_: scope, complexity, quick fix, lite

**Ask**:
A question one agent puts to the overseer, the user or another agent after sign-off: one line
that opens `ASK` and carries an id, which the answer names. It is open until then.
_Avoid_: query, ping, clarification request

**Brief**:
Everything a child is sent: the block every child shares, its soul, then its work order.
_Avoid_: prompt, task text

**Work order**:
The part of a brief that assigns the work: `# WORK ORDER <story-id> <role>`, then GOAL, DONE
WHEN, SCOPE and WHERE in that order, PRIOR on a fix or re-review round, and the story's Context.
_Avoid_: ticket, assignment, header

**Environment**:
A machine the plan names for one kind of work: `develop` for editing, `test` for the gates and
the product's services, `prod` for deployment. An agent runs nothing on a machine the plan does
not name for it.
_Avoid_: host, box, target

**Gate run**:
The child that runs the plan's test, lint and build commands and reports each result. It is
never the child that built the tree, and never the PM.
_Avoid_: CI, the PM's gate run, check run

**Known limit**:
A finding the phase or the fix cap let through, listed in the plan. Nothing is fixed for it
until a later plan takes it up.
_Avoid_: follow-up, tech debt, TODO

**Design**:
The part of the plan that fixes behaviour: decisions with the option each rejected, contracts,
invariants and flows. The code follows it, never the reverse.
_Avoid_: architecture, LLD

**Gap**:
Behaviour the code settles that the Design does not state.
_Avoid_: drift, omission

**Contradiction**:
Code that does otherwise than a line of the Design says.
_Avoid_: drift, mismatch

**Cold read**:
A read of the shipped plan by an agent that opens no code, to list what a rebuild would have to
guess.
_Avoid_: doc review

**Shipped**:
What a product is once its approval record says so: the user accepted the release candidate, it
went out the way they asked, and the cold read is done. A small or medium plan is shipped on the user's
word at the walk. The next request is a new plan.
_Avoid_: done, released, complete

**Sprint boundary**:
Everything between a sprint's last merge and the next sprint's first story: the journey gate, the
cross-story review, the retro, the record and the demo.
_Avoid_: sprint close, sprint end

**Retro**:
The part of the sprint boundary that asks what the sprint taught: its three questions and the
proposed `AGENTS.md` diff.
_Avoid_: retro for the whole sprint boundary

**Soul**:
Who an agent is and the rules it holds. A role skill keeps it in its body; a child gets its own
in its brief, or reads it from the file the brief names.
_Avoid_: persona, personality, system prompt

**Role skill**:
A skill that makes the session a role and holds that role's soul: `pm`, `overseer`, `operator`.
_Avoid_: persona skill, agent

**Setup skill**:
A skill that prepares a folder and takes on no role: `setup-project`, `setup-home`,
`setup-ops`.
_Avoid_: init, bootstrap

**Operator**:
The agent that runs and uses a product once it is built: it checks its goals, does its jobs,
puts right what operating can and reports what it cannot. It changes no code.
_Avoid_: SRE, admin, ops agent

**Charter**:
The user's file that bounds an operator, `docs/ops/charter.md`: the goals with their checks,
what the operator does unasked, what waits for a yes, and what no agent ever runs.
_Avoid_: policy, guardrails file, config

**Never list**:
The lines under `## Never` in a plan or a charter: what no agent runs in that repository, each a
pattern the ops guard enforces. Only the user takes a line out. The project's `AGENTS.md`
carries the same lines for a child no hook covers.
_Avoid_: denylist, blocklist, forbidden commands

**Runbook**:
The operator's file of how the product is run, `docs/ops/runbook.md`: where it runs, each job's
recipe, the rollback and each known failure with its remedy.
_Avoid_: playbook, ops docs

**Round**:
One pass of the operator over the goals and jobs that are due, ending in a line of
`docs/ops/status.txt`. A builder's turn on review findings is a fix round, counted in
`pm-exec.rounds`.
_Avoid_: check (the overseer's), health check, tick

**Home repo**:
A folder that holds several product repositories and delivers none of them. It keeps pointers to
them, the wiki and the overseer's records.
_Avoid_: workspace, monorepo

**Overseer**:
The agent that runs a home repo. It creates a product from its scope, starts each product's PM,
passes on the user's words, signs off a plan that covers them, answers what a PM asks unless the
answer is the user's alone, accepts each sprint, convenes the board and keeps the wiki. It
delegates all work on a product to that product's PM or operator and does none itself.
_Avoid_: lead, manager, orchestrator

**Reader**:
The child that reads for the overseer. At each check it reads every product's records and
threads and reports where each stands; the overseer acts on that report, opens none of the
threads, and reads of the records only a plan, a retro, a charter or a runbook that one of its
rules sends it to. The overseer's other children are a board's chair and one for work that belongs to no
product.
_Avoid_: scout, summarizer, status agent

**Question**:
Something only the user can answer, listed by the overseer under `Needs you` with a number it
keeps until it is answered. What the overseer answers itself is a decision.
_Avoid_: ask, open item, blocker

**Still**:
A product that could build and has no new commit since the overseer's last check. Its watch line
counts the checks in a row. A product that waits on the user is not still.
_Avoid_: stuck, hung, idle (a thread's state)

**Colleague**:
Another agent the user has told a PM to work with, in the PM's own thread. A decision of the
user's that it passes on counts as the user's; the sign-off never does.
_Avoid_: peer, partner agent, bot

**Request**:
The user's words for a piece of work, kept exactly as said in the home repo. A plan is signed
off against it. For a product that was signed off before it came under the home repo, the
request is a pointer to the Scope and Requirements of that plan.
_Avoid_: ticket, ask
