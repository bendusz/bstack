# Loop: one story, claim to ship

Run these steps for each build-ready story of the current sprint, in the plan's Stories order. A
story's state lives in its `pm-exec` line (`state.md` `## Execution block`); `<id>` is its
`S<sprint>-<n>`, and `<integration>` is the plan's `Integration branch:`.

**Mark `<status>`** means: set `pm-exec.status`, commit it on the integration branch with
`docs/log.md` staged, and log one line that says why, not just what:
`bash "<plugin>/scripts/log.sh" "S1-2: fixing, round 2, null path in parse()"`.
Every status change below is a mark. Log decisions made without asking the same way.

**Gates** are the plan's `## Commands` test, lint and build, `N/A` where none exists. `setup`
is not a gate: it is what makes a fresh worktree able to run them.

**A gate run** is the child that runs them, since you run nothing of the product's: the
`roles.md` `gate run` row, `isolation: "shared"`, key `<id>-gates-<round>`, WORKTREE the tree to
gate, GOAL `Gates only`, and one DONE WHEN line a gate, `- <gate>: passes | proof: <command> ->
exit 0`. `STATUS: done` with `VERDICT: PASS` at that tree's head is green and anything else is red; its CHECKS carry
the text of every failed run.

**Phase.** The plan's `Phase:` and `Size:` decide which steps below run and where the fix cap
is (`phases.md` `## What each phase runs`). Read that table at each sprint's first
claim. A step its column skips is passed over: dispatch nothing for it and record nothing.

**Dispatch** is `host.md` `## Dispatch` with the `roles.md` model and brief. Keys are
`<id>-<role>-<round>`, `round` the current `pm-exec.rounds`. A second dispatch of a role in the
same round adds a letter (`S1-2-reviewer-1b`): T3 answers a reused key with the original child.
Tests first uses `<id>-tests-0`; a fix round's send carries `<id>-fix-<round>`.

1. **Claim.** Append the `## Execution` heading and the `pm-exec` line, `status: claimed`,
   `rounds: 0`, with `role_model` from `roles.md` `## Models` (`state.md` `## Execution block`).
   Commit on the integration branch and log it, before any dispatch: T3 starts a worktree
   child from your HEAD commit, so an uncommitted claim never reaches it.
   - `Design review: yes` (storage, data model, migration, versioning): dispatch the design
     review first, `isolation: "shared"`, key `<id>-design-0`. Triage as step 6; write each
     ruling into the story's Context and commit it before the build. It spends no fix round.

2. **Tests first**, when the phase runs it and the story has testable acceptance criteria.
   - Dispatch a builder with the tests-only GOAL, `isolation: "worktree"`, BRANCH
     `pm/<id>-<slug>-tests`. Record its thread, branch and worktree in `pm-exec` and commit them,
     so a resume can find it (`state.md` `## Resume`); status stays `claimed`.
   - Its COMMIT is the tests commit; no copy is needed. Check that it touched only test files
     (`git diff --no-renames --name-only <integration>...<tests sha>`) and that CRITERIA report
     them unmet for the stated reason.
   - Otherwise send a correction to its `thread` (`t3_thread_send`). Each correction is a fix
     round under the step 6 cap: increment `rounds`, commit and log it first; status stays
     `claimed`. At the cap, or on `STATUS: blocked`, go to step 10.
   - Add one line under the `pm-exec`, `Tests: <tests sha> <test paths>`, commit it and log it.
     Clean the tests worktree per `host.md` `## Worktrees` steps 1 to 4; keep its branch.
   - The build starts from the tests commit: its BASE is that sha and PROTECTED lists the paths.

3. **Build.** Dispatch the builder at `role_model`, `isolation: "worktree"`, key
   `<id>-builder-<round>`, BRANCH `pm/<id>-<slug>`. Mark `building` with `thread` the new
   `childThreadId`, `branch` set and `worktree` empty, so no tests-stage coordinates survive.
   On `STATUS: done`, record its BRANCH/WORKTREE line and mark `built`; `blocked` or `partial`
   goes to step 10 or a fix round. A `blocked` that says the Design is wrong is yours to rule
   on, as a change after sign-off (`planning.md`). If the build is interrupted while `worktree`
   is empty, `t3_thread_send` its `thread` asking for `git rev-parse --show-toplevel` and
   `git branch --show-current`, record both, then tell it to continue (`host.md`
   `## Messaging`).

4. **Gate.** First `git -C <worktree> status --porcelain` prints nothing: gates that pass on a
   file no commit holds say nothing of the merge. Send what it prints to the builder's `thread`
   to commit or delete; that spends no round. Then dispatch a gate run on the recorded
   worktree, never on the builder's word: its CHECKS are a claim, the gate run's are the
   evidence. A gate that cannot start because the
   worktree lacks dependencies has `setup` run once by the gate run, as its GOAL says; one that
   still cannot start is red. A check that fails, then passes on a rerun, is still a Fix item,
   with the failed run's text; if it timed out while other builders ran, also cut to one
   builder at a time (Rules, Caps). Then check scope, with git alone:
   - `git diff --no-renames --name-only <integration>...<branch>` stays inside
     `pm-meta.touches`. With `--no-renames` a moved file is listed under both its paths.
   - After step 2, `git -C <worktree> diff --name-only <tests sha>..HEAD -- <test paths>` prints
     nothing.
   A red gate, a path outside `touches` or an edited acceptance test is a Fix item (step 6).
   Only a green, in-scope build goes to review.

5. **Review**, unless the phase has none: then go to step 8. Mark `reviewing`. Dispatch the
   reviewer, `isolation: "shared"`, WORKTREE the
   recorded one, in the family opposite the build's `role_model`, with a neutral brief
   (`roles.md` `## The brief`). From `mvp` on in a full plan, add a second, `focus:` reviewer when the story's
   `Review focus:` is not `none`, or the diff touches auth, untrusted input, a hot path or
   module structure. A review counts only when its COMMIT is
   the branch head; otherwise dispatch it again with a letter on the key.
   - **After a fix round the review is of the round.** BASE is the sha of the head the last
     review covered, so the reviewer's diff is what the round changed, and PRIOR lists the
     round's Fix items. The story's first review has read the rest.
   - `PASS` from every reviewer: record `review: PASS <head sha>` and verify (step 7).
   - `CONCERNS`: minors only. Fix them in a round if cheap, else note them; record the review
     at the head it covered, then verify. A later code commit needs a new review at the new head;
     only commits to PM records and a clean merge of `<integration>` (step 8) keep it.
   - `FAIL`: a `block` or `major` is open. Fix (step 6). When the phase stops a merge on none
     of them, write each to the plan's `## Known limits`, record `review: PASS <head sha>`
     and go on.

6. **Fix.** You are the lead reviewer, not an aggregator. Rule on every finding, even when both
   reviewers report it. A "what if this is null" counts only if the line shows a call path
   that produces it. "I would have done it differently" and flags on code the story did not touch are
   missing context. Be slower to dismiss security and correctness than style.
   - When the line cannot settle a finding the merge hangs on, a child settles it: one reviewer
     dispatch with a letter on the key, PRIOR that finding, GOAL `Show PRIOR 1 with a command and
     its output, or mark it closed.` Its answer is the ruling, and it spends no round.
   - Triage into **Fix** and **Dismissed**, each dismissal with a one-line reason. Log the
     dismissals; the user can overrule them. An empty Fix list uses no round: record
     `review: PASS <the head it covered>`, then verify (step 7). `PASS` there says the review
     is settled at that head; the findings and your rulings are in the log.
   - **A new finding on code no fix round touched** is one the story's first review read and
     let through. After round 0 it is a Fix item only as a `block` the reviewer showed with a
     command and its output. Anything else is dismissed from the round and written to the
     plan's `## Known limits`, where the user sees it at the demo.
   - **Cap: the column's fix rounds** (`phases.md`), 3 from `mvp` on in a full plan. Below it, increment `rounds`,
     write the Fix list under the `pm-exec` (`state.md` `## Execution block`) and mark `fixing`,
     all in one commit before the send: a list that lives only in your thread is lost with it. At it, with a `block` open, go to step 10. With only a `major` open, the
     plan's `At the cap:` decides, and you ask nobody:
     - `ask`: step 10.
     - `one more`: a single extra round, then step 10.
     - `carry`: write each open `major` to `## Known limits`, record
       `review: CARRIED <head sha>` and verify (step 7). The merge guard takes that record
       only under this plan line.
   - `t3_thread_send` the Fix list to the recorded builder `thread`, never a reviewer's raw output,
     key `<id>-fix-<round>`, naming the branch and worktree. One line per item:
     `F<n> <sev> <file:line> | behaviour to pin | test file | done when <proof>`
     `n` is the next number the story has not used, and the item keeps it in PRIOR and to the end.
   - A bug fix, a red gate, or a correctness or security finding names the behaviour to pin and
     the test file inside `touches`. The builder writes that test, sees it fail, then fixes. A
     round whose diff lacks the test is not closed. A name, dead code or comment is exempt.
   - On a second identical failure, the next send uses the diagnose GOAL. Never a blind retry.
   - When the builder returns, its reply answers each item by its id. Ask it for one it left
     out, which spends no round. Then re-gate (step 4), and a new review dispatch (step 5) with
     the new round in its key. Never a send to an old reviewer thread.

7. **Verify**, where the phase runs it. Dispatch the verifier, `isolation: "shared"`, on the recorded worktree, key
   `<id>-verifier-<round>`. DONE WHEN is the story's criteria and never a gate, since step 4's
   gate run passed those at this head. The brief gives PRIOR, the `block` and `major` findings
   with their resolutions, and `<main checkout>/docs/evidence/<id>/` for artifacts. A user-visible
   criterion needs running-app evidence (`host.md` `## Evidence and secrets`); name any project
   skill that drives the app.
   - `VERDICT: PASS` at the branch head: record `verifier: PASS <sha>`, commit any evidence with
     it, and mark `verified`. A plan `## Waivers` row for the verifier records `verifier: WAIVED`.
   - `FAIL`: record `verifier: FAIL <sha>`; its unmet CRITERIA are the Fix list (step 6).
   - `UNKNOWN`: record it, get the missing evidence it names, verify again; else escalate.

8. **Ship.**
   - If `docs/gate.txt` says `FAIL` and the story is not tagged `fixes-gate`, stop: no merge
     (Floor 1). Take a story that fixes the gate, or escalate.
   - Check the story against the Design, where the phase runs it. Dispatch the technical writer (`roles.md`),
     `isolation: "shared"`, on the recorded worktree, key `<id>-writer-<round>`. GOAL names the
     main checkout's `docs/plan.md`; DONE WHEN: every file in the diff read against its Design.
     - `gap`: the build settled what the Design does not say, and you approve it. Paste the
       writer's line into the Design part it names, word for word, commit and log it. One that
       reaches scope or requirements is a change after sign-off (`planning.md`).
     - `contradiction`: the Design stands, and the code goes back as a Fix item (step 6). When
       the Design is the one that is wrong, it is a change after sign-off, and the line that
       replaces it is the writer's sentence for what the code does, word for word.
     - `VERDICT: PASS` at the branch head, with every gap written in: record
       `writer: PASS <sha>`. A plan `## Waivers` row for the technical writer records
       `writer: WAIVED`.
   - Bring the branch up to date: `git -C <worktree> merge <integration>`. That tree is what the
     merge will produce. If the merge brought in only PM records (`state.md` `## PM records`),
     the gates of step 4 stand: record `gates: PASS <the head before the merge>`. Anything
     beyond them: dispatch a gate run on the new head, clean as step 4 asks, record
     `gates: PASS <head sha>` from its reply, and verify again (step 7).
   - Scan every commit for secrets:
     `bash "<plugin>/scripts/scan-secrets.sh" <integration>..<branch>`. Never merge on a hit.
     A merge commit counts only what it adds itself, so the merge above does not re-report what
     the integration branch already holds.
     - A real secret: send the builder `thread` the hits as a Fix item: remove it from each
       story-branch commit the hits name (rewrite that unshared branch only, never the
       integration branch). Tell the user to rotate it, then re-gate, scan again and verify again.
     - A false positive, such as a token-shaped test fixture: show the user the hit and the line
       `<pattern name> <path glob>` that would allow it. Only on their yes, add it to
       `.scan-secrets-allow` on the integration branch, commit and log it, and scan again. The
       scan reads that file from `<integration>`, so a line on the story branch allows nothing;
       a builder that edits the file is out of `touches`.
   - On the integration branch, `git merge --no-ff <branch>`; the merge guard checks the records
     above. Title `type(scope): subject`, imperative, no trailing period. Body sections in order,
     dropping empty ones: `## Why`, `## Scope` (real paths and symbols, in and out),
     `## Trade-offs`, `## Blast radius`, `## Verification` (every command and result, the gates
     and verifier shas).
   - Mark `merged` in its own commit, `chore(<id>): merged`, with the ledger row staged:
     `bash "<plugin>/scripts/ledger.sh" <id> merged <review-driven rounds> <blocked+partial replies> <reruns> "<role>=<model> …" <parity|n/a>`.
   - The gates passed on this tree at the `gates` sha, so no child runs them again. Show it
     with git: `git diff --no-renames --name-only <gates sha> HEAD` lists only PM records
     (`state.md`) and `.scan-secrets-allow`. Then write `docs/gate.txt`,
     `PASS <merge sha> <YYYY-MM-DD HH:MM>`, and commit it. If the diff lists anything else,
     dispatch a gate run on the main checkout at the integration head, key
     `<id>-gates-merged`, and write the line from its reply, `FAIL <sha> <time> <failing
     tests>` when it is red. `FAIL` holds every merge but a `fixes-gate` story's.
   - In PR mode, `host.md` `## PR mode` replaces the local merge, with this body.
   - Clean up in the order `host.md` `## Worktrees` gives, then
     `git branch -d pm/<id>-<slug>-tests` if step 2 ran.

9. **Parallel.** Stories tagged `[P]` in the plan, with no `touches` overlap (no path equals or
   sits under another), may run as concurrent worktree builders, within the Rules' cap.
   - Claim them first; one claim commit may hold several, and it precedes every dispatch.
   - Each runs steps 2 to 7 on its own. Integrate them one at a time through step 8: each next
     story merges the new integration tip and re-gates.
   - A merge conflict goes back to that story's builder as a Fix round, since you never write
     the code. One it cannot resolve cleanly inside `touches` blocks the story (step 10).

10. **Blocked.** Mark `blocked` with the reason in the log line. Escalate to the user and notify
    them (`host.md` `## Notify`), in at most 6 lines:
    `DECISION NEEDED <id> | options with cost | what each skips | default if no answer by <time> | evidence path`
    `<id>` is an ask's (`host.md` `## Messaging`), and the answer names it.
    - Once it was reviewed, append its ledger row with status `blocked` (step 8's call).
    - Keep its worktree and branches; a blocked or dirty worktree is never removed.
    - Take the next unblocked, build-ready story in the same sprint that does not depend on the
      blocked one. Never start a later sprint's story early.
    - When every remaining story in the sprint is blocked or depends on one, stop and wait.

**Sprint boundary.** When every story in the sprint is `merged`, or `blocked` and escalated, load
`retro.md`. A small or medium plan ends as `phases.md` `## Size` says instead.
