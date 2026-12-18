# Phases: what is being proven, and what it costs

A plan builds one phase at a time. The phase says what is being proven and to whom, and that sets
how much of `loop.md` runs, unless the plan's `Size:` is `small` (`## Size`). The plan's `Phase:`
is the one being built; its `## Phases` lists
every phase the product will pass through, each with a goal and an exit. A product starts at the
phase that fits the request and may skip any.

## The five
- `poc`: the idea can work. One question answered, for the user alone; the code may be thrown away.
- `demo`: what it will look like and do, shown to someone. Made-up data is fine. It has to look
  right and run the path that is shown.
- `mvp`: the first real users do the main job with it.
- `prod`: users depend on it.
- `expansion`: more for a product already in production. What it does today keeps working, so
  `## Acceptance` names the parity check.

Propose the lowest phase that delivers what the user asked for, say what it leaves to a later
one, and let the user pick. A page to show a partner is a `demo`, whatever words of quality come
with it.

## What each phase runs
| | `poc` | `demo` | `mvp` | `prod`, `expansion` | `Size: small` |
|---|---|---|---|---|---|
| Tests first (`loop.md` step 2) | no | no | yes | yes | no |
| Review (step 5) | none | one reviewer | yes | yes | one reviewer |
| Stops a merge | a red gate | a red gate, a `block` | and a `major` | and a `major` | and a `major` |
| Fix rounds, the cap | 1 | 1 | 3 | 3 | 1 |
| Verifier (step 7) | no | no | yes | yes | no |
| Technical writer (step 8) | no | no | yes | yes | no |
| Journey gate (`retro.md` `## 0`) | no | yes | yes | yes | no |
| Cross-story review (`retro.md` `## 1`) | no | no | yes | yes | no |
| Before it goes out | the user looks | the user walks it | `acceptance.md` | `acceptance.md`, then `release.md` | the user walks it |

- A step the column skips needs no `## Waivers` row and leaves its `pm-exec` field out. The merge
  guard reads `Phase:` and `Size:` and asks for what the column names.
- A finding the phase lets through, such as a `major` in a `demo`, is one line in the plan's
  `## Known limits`: story, severity, file and line, what breaks. Nothing is fixed for it now.
- A `poc` or `demo` cuts no release candidate. It ends at its last sprint's demo, when the user
  says the exit is met.
- A plan with no `Phase:` line is an `mvp`, or `prod` where it says `Release: production`.

## Size
`Size:` is `full` or `small`; a plan with no line is `full`. Small is a matter of size, not of
worth: one builder makes the whole change in one sitting, about 1,500 changed lines at most,
nothing is deployed where users depend on it, and no stored data is migrated by hand or by a
job. Several commands or features of one program are still one story at that size, and a file
format the program upgrades itself is no migration. When the request fits, recommend `small`,
say what it leaves out and what `full` would add in time and in stops, and let the user pick. A
small plan runs the last column whatever its phase, but a `poc` keeps its own column, which asks
for less. And:
- **The plan is short.** The request, the user's answers as numbered `AC-` lines, the Design in
  a few lines, and one story. Those requirements are the whole definition of done. No spec, no
  plan researcher, no skeleton and no story for an app-driving check, since the walk is that
  check. `## Phases` holds the one row.
- **Questions and sign-off share a reply.** When you propose small, commit the plan with your
  defaults written in and ask your questions with it. `## Environments` and `## Never` gain
  no line in that commit (a first plan's stay empty, and a shipped product's keep what they
  hold): a line there binds from the commit on, and both are the user's to give. A typed reply that answers them and approves is the sign-off of the plan as those
  answers make it: write them in, commit, and record that commit.
- **A finding counts against a requirement.** Rule each one (`loop.md` step 6) against the `AC-`
  lines and what worked before the change. What breaks neither, and is no security `block`, is
  one line in `## Known limits` for the user at the walk: never a Fix item, never a new
  requirement. With nothing left to fix, record `review: PASS <the head it covered>`.
- **It ends at the walk.** No retro, release candidate, `release.md`, completion report or handoff. After the
  merge, once the gate run on it passes, tell the user what to try and where, with
  `## Known limits`. A gate that fails there goes to the user with what failed, and nothing is
  offered for a walk until it passes. On their word that it is right, write the shipped record
  (`state.md` `## Approval`): `shipped_sha` is the merge commit they walked, and no cold read
  is owed.
- **It grows by the user's word.** When the work turns out to need a second story or a step this
  column skips, say so with the cost and ask; `Size: full` is a change after sign-off
  (`planning.md`).

## The phase is the scope
What the phase's exit does not need is not built in it. A requirement, an idea or a
recommendation of that kind goes into the `## Phases` row of the phase it belongs to, and the
sprint carries on. Bringing it into the phase being built is a scope change, the user's
(`planning.md` `### Change after sign-off`).

## The next phase
When the user says the exit is met, the next phase is planned on this one: set `Phase:`, turn
its row into Scope, Requirements and Stories, take `## Known limits` as its first candidates,
and get sign-off again (`planning.md` `### Change after sign-off`, a material change). Code a
`poc` or `demo` left behind stays only where the new Design keeps it.
