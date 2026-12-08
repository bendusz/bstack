# Phases: what is being proven, and what it costs

A plan builds one phase at a time. The phase says what is being proven and to whom, and that sets
how much of `loop.md` runs. The plan's `Phase:` is the one being built; its `## Phases` lists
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
| | `poc` | `demo` | `mvp` | `prod`, `expansion` |
|---|---|---|---|---|
| Tests first (`loop.md` step 2) | no | no | yes | yes |
| Review (step 5) | none | one reviewer | yes | yes |
| Stops a merge | a red gate | a red gate, a `block` | and a `major` | and a `major` |
| Fix rounds, the cap | 1 | 1 | 3 | 3 |
| Verifier (step 7) | no | no | yes | yes |
| Technical writer (step 8) | no | no | yes | yes |
| Journey gate (`retro.md` `## 0`) | no | yes | yes | yes |
| Cross-story review (`retro.md` `## 1`) | no | no | yes | yes |
| Before it goes out | the user looks | the user walks it | `acceptance.md` | `acceptance.md`, then `release.md` |

- A step the phase skips needs no `## Waivers` row and leaves its `pm-exec` field out. The merge
  guard reads `Phase:` and asks for what the column names.
- A finding the phase lets through, such as a `major` in a `demo`, is one line in the plan's
  `## Known limits`: story, severity, file and line, what breaks. Nothing is fixed for it now.
- A `poc` or `demo` cuts no release candidate. It ends at its last sprint's demo, when the user
  says the exit is met.
- A plan with no `Phase:` line is an `mvp`, or `prod` where it says `Release: production`.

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
