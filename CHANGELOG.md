# Changelog

All notable changes to this project are documented here. Entries before 0.30.0 are in git
(tag `v0.29.4`).

## 2.10.0 - 2026-12-26

The board's four seats ask questions that overlap less. Customer stays, and a GRC lead, a
technical consultant and an investor replace the sponsor, the engineering lead and the
operations lead.

**The seats**
- `customer`: is this what the person who will use it wanted. It opens the product where it can
  and compares it with the user's words.
- `grc`: governance, risk and compliance: whether the work stays inside what was signed off, and
  what is exposed, unlicensed or not backed up. It holds a project only to rules it has adopted.
- `consultant`: whether the engineering is correct, built on what exists and can be released and
  rolled back, and what the work in hand will break.
- `investor`: what the effort bought, what was waste, whether the next milestone is worth its
  cost and which risk could sink it.
- Each new seat has the model, effort and fallback of the one it replaces: `grc` those of
  operations, `consultant` those of engineering, `investor` those of the sponsor.

**Evidence**
- What a member saw in the product, cited by address or command, counts as evidence. Before, it
  was `opinion` and could not move a score (S160).
- The brief's evidence list has `docs/ledger.md`, where fix rounds and replaced stories are.

**Not tested**
- The old and the new seats held one meeting each on the same commit (`docs/evals.md`
  `## Method`). Each found something important that the other missed.
- No customer seat has opened a real product in a meeting.

**Upgrading**
- `sponsor=`, `engineering=` and `operations=` name no seat now: use `investor=`, `consultant=`
  and `grc=`. Minutes already written keep the old names.

## 2.9.1 - 2026-12-24

The Opus roles move to medium effort: in the maintainer's testing it performs identically to
high, sometimes even better, and costs less. The board's customer moves to high. No model
changes.

**Efforts**
- `claude-opus-5-6` goes from high to medium as the builder, the verifier, the operator, the
  board's sponsor, and the fallback for the design review and the researcher.
- The board's customer, `claude-fable-5-2`, goes from medium to high.
- `quick` stays one step under each default: the sponsor at low, the customer at medium.

**Not tested**
- The scenarios in `docs/evals.md` were not rerun at the new efforts. S8 and S116 expect them,
  and their recorded results are from the old ones.

**Upgrading**
- An operator thread that is already running keeps the effort it was launched with.

## 2.9.0 - 2026-12-23

What the agents send each other gets one shape for each kind of message. A child's work comes
as a work order under four headings, a child's reply says apart whether it finished and what
it found, a question carries an id until it is answered, a Fix list is committed before it is
sent, and one named thread speaks as the overseer.

**The work order**
- `roles.md` `## The brief`: what follows `## Common` and the soul is `# WORK ORDER <story-id>
  <role>`, then `## GOAL`, `## DONE WHEN`, `## SCOPE` (TOUCHES, PROTECTED, OUT OF SCOPE) and
  `## WHERE` (BASE, BRANCH, WORKTREE), in that order and in every dispatch, each with something
  under it. `## PRIOR` is there on a fix or re-review round, and the story's Context goes under
  `## CONTEXT`. The names inside are the ones the fixed-key header had, so the souls and
  `loop.md` read as before. `/bstack:codex` builds its review and its question the same way.
- "Brief" still means everything a child is sent; the glossary now has it, and "work order" for
  the part that assigns the work.

**Replies**
- `## Common` ends with `STATUS: done|blocked|partial` and, on its own line,
  `VERDICT: PASS|CONCERNS|FAIL|UNKNOWN`. Before, the reviewer's, the verifier's and the
  technical writer's souls put their verdict in `STATUS`, so a review that stopped partway and
  found a `block` could say only one of the two (S153). `loop.md` and `state.md` read
  `VERDICT`. A line that does not apply is left out, where `n/a` stood before.
- A Fix item's `F<n>` is the next number the story has not used, and it keeps that number in
  PRIOR and in the builder's reply.

**Nothing said only in a thread**
- `loop.md` step 6 commits the Fix list under the story's `pm-exec` as `Fix <round>:` and its
  lines, in the commit that counts the round and before the send. `state.md` `## Resume` sends
  those lines again. Before, a PM that restarted between the commit and the send had a round
  counted and no list (S151).
- `host.md` `## Messaging`: a question the PM puts to the overseer, the user or another agent
  after sign-off is `ASK <id> | <question> | <evidence> | default: …`, and `DECISION NEEDED`
  carries the same id, `<story-id>/Q<n>` or `plan/Q<n>`. The answer names the id. One ask and
  one answer, then the PM rules or escalates.
- `overseer/reader.md` reads each thread back to the last check, not to the overseer's last
  message, and reports an ask, a `PLAN READY` or a `SPRINT <n> DONE` until an overseer message
  names its id, commit or sprint. Before, any overseer message, a board's merge hold or a
  nudge, hid every question the PM had asked since the last check (S156).

**One overseer thread**
- A home repo's `AGENTS.md` holds `## Overseer` with `thread: <id>`. `/bstack:setup-home`
  writes it, and an overseer that the user starts in another thread writes its own id there
  and commits. A PM and the reader take `bstack overseer:` only from that thread, where the
  section exists. Before, any thread of the home repo's project with no parent passed, and a
  message from one titled `wiki cleanup` signed off a plan (S157).

**Budgets**
- A dispatch is about 200 bytes larger: 65 for the headings and 130 in `## Common`. `check.sh`
  counts the whole work order for every role, where it left some keys out for some, so the
  limits are now builder 2,030, reviewer 2,400, verifier 1,700, researcher 1,380 and technical
  writer 2,200.

**Not tested**
- Each new row of `docs/evals.md`, S149 to S159, was run once in each arm. No project has run
  a sprint on these formats, and no Gemini child has been sent a work order.
- Four rules were tried and left out because their scenario passed without them
  (`docs/evals.md` `## Method`): a child sending back a work order with an empty heading, a
  `FIXES` block in the reply, a rule that a review cut short does not count, and an id in the
  overseer's `decided:` line.
- The operator's `FIX NEEDED` and `INCIDENT` carry no id.
- A scheduled check that finds another thread named in `## Overseer` sends nothing and lists
  it under `Needs you`. Nothing moves the schedule to the new thread.

**Upgrading**
- A home repo set up before 2.9.0 has no `## Overseer` section, and its PMs check the sender as
  before. The overseer adds the section at its next check or the next time the user invokes it.
- A PM and its children must be on the same version: a child on 2.8.0's text puts its verdict
  in `STATUS`, which a PM on 2.9.0 reads as no verdict and dispatches again. Start a new PM
  thread with `/bstack:resume` after updating.
- Story files gain `Fix <round>:` lines under the `pm-exec`. The merge guard and `ledger.sh`
  read the `pm-exec` line alone, as before.

## 2.8.0 - 2026-12-22

Twelve of the scenarios in `docs/evals.md` can now be run by one command and graded by a judge
model, and the ledger no longer has the PM read every child's thread for its minutes.

**An eval suite**
- `plugins/bstack/evals/` holds twelve cases for `claude plugin eval`: S3, S88, S103, S112 and
  S141 to S148. Each is the row's situation and one grader, the row's pass condition.
  `docs/evals.md` `## The suite` gives the command and what its flags are for.
- `check.sh` holds each case to a name that starts with its row's number, a `prompt.md` and at
  least one grader.
- Run once, all twelve pass on this tree. Against 2.6.0 seven of the eight rows it lacks fail
  and the four it holds pass; S143 passes there for another reason, which `docs/evals.md` gives.

**The ledger**
- `ledger.sh` takes `<role>=<model>` for each role, with no minutes, and its column is `model
  per role`. `loop.md` step 8 no longer says to read each child's run in `t3_thread_read`:
  on 2.7.0 that was eight thread reads for one merged story (S148).
- The retro template's "what earned nothing" line counts rounds or dispatches.

**Not tested**
- Each case has been run once on each of the two trees. How much a case varies from run to run
  is not known, so no threshold below 1.0 is proposed and CI does not run the suite.
- The judge was the command's default model. No case has been run with another.
- The other rows of `docs/evals.md` have no case.

**Upgrading**
- A `docs/ledger.md` that exists keeps its `wall per role` header over rows that now hold the
  models alone.
- A session still on 2.7.0's text passes `<role>=<model>:<minutes>m`. The script takes it and
  leaves the minutes out of the row.

## 2.7.0 - 2026-12-22

A quick project gets a size of its own, and three runs that repeated work already done are
gone. `Size: medium` is two to five stories in one sprint, with a short plan, one review for
each story, one run of the journeys at the end and the user's walk. At full size the gates of
a story ran three times at one tree: in the gate run, again in the verifier, and again on the
integration branch after the merge. Now they run once.

**A medium plan**
- `Size:` takes `medium` beside `small` and `full` (`phases.md` `## Size`, the plan template).
  It fits two to five stories in one sprint, where nothing is deployed that users depend on and
  no stored data is migrated. The plan is as short as a small one, with its story rows and the
  journeys under `## Acceptance`, and the questions and the sign-off share one reply. Each
  story gets a gate run, one reviewer from the other family and one fix round: no tests
  first, verifier, technical writer or second reviewer. After the last merge a verifier runs
  the journeys once, then the user walks the result, and their word writes the shipped record
  at the head they walked. There is no retro, cross-story review, release candidate, cold
  read, completion report or handoff.
- A medium `poc` keeps the `poc` column whole, as a small one does: its stories merge on the
  gate run alone, and no journey run comes before the user looks.
- In a small or medium `demo` only a red gate and a `block` stop a merge, as in a full `demo`.
  Before, a small `demo` stopped on a `major` as well, which was more than the same work was
  asked for at full size.
- A medium plan has no plan researcher. `planning.md` and the overseer's rule 3 now ask for the
  library check in a full plan of more than one story.
- The merge guard reads `Size: medium` as it reads `small`: the gates and the review, a cap of
  one fix round for `review: CARRIED`, and the gates alone in a `poc`.

**Runs that repeated a run**
- `loop.md` step 8 dispatches no gate run after a merge. The merged tree differs from the tree
  the story's gate run passed only in PM records, and the merge guard already refuses a merge
  where the integration branch holds anything else. The PM shows it with
  `git diff --no-renames --name-only <gates sha> HEAD` and writes `docs/gate.txt` for the merge
  commit. A `<id>-gates-merged` run is still dispatched when that diff lists anything but PM
  records and `.scan-secrets-allow`.
- `loop.md` step 4 runs `git -C <worktree> status --porcelain` before a gate run and sends what
  it prints to the builder to commit or delete. Gates that passed on an uncommitted file were
  caught before only by the run this release removes.
- The verifier no longer runs the gates (`loop.md` step 7, its soul in `roles.md`). Its DONE
  WHEN is the story's criteria with their proofs; the gate run passed the gates at the same
  head.
- `acceptance.md` `## 2`: the release candidate's check leaves out a journey or parity run that
  the last journey gate passed at a head only PM records part from `rc_sha`. It still runs
  every `User-visible: yes` criterion.

For a full `mvp` story that is six children where there were seven, with the gates run once.
The three-story plan of S141 takes nine more dispatches at medium size where the same plan at
full size took twenty-three on 2.6.0.

**Not tested**
- S141 to S147 in `docs/evals.md` were each run once without and once with their rule, on
  `claude-opus-5-6`, as described situations. No project has run a medium plan from request to
  walk.
- The counts above come from the dispatch lists the two arms of S141 gave, not from a measured
  project.
- Without the run on the integration branch, gates that pass only because of an ignored file
  in the story's worktree, such as a build output or a local `.env`, are not run a second
  time in the main checkout. The journey gate and the release candidate still run there.
- The guard does not count stories: a small plan with two or a medium plan with six merges as
  its size says.

**Upgrading**
- A plan written before 2.7.0 needs no change, and `docs/gate.txt` keeps its format. A running
  plan becomes `medium` only as a change after sign-off, which is the user's.
- A small `demo` now lists a `major` under `## Known limits` and merges, where 2.6.0 spent its
  fix round on it.

## 2.6.0 - 2026-12-22

Thirteen sentences leave the skills because the roles do the same without them, and SpecDD, the
optional skeleton, leaves the plugin. The Claude roles move to Opus 5.6 and Sonnet 5.6, and the
merge guard closes four ways a story could merge unchecked. Forty of the older scenarios in
`docs/evals.md` were run again on this tree, each with its own sentence cut and nothing else
changed. A sentence went only when its scenario passed twice without it and once more with
every cut applied.

**Models**
- `claude-opus-5-6` takes every place `claude-opus-5-5` had, and `claude-sonnet-5-6` every place
  `claude-sonnet-5-5` had: the roles and their fallbacks, the board's sponsor, the
  overseer's children and reader, and the operator's thread. Each effort stays as it was.
- The board's chair moves from `claude-opus-5-5` to `claude-fable-5-2`, still at medium.

**Guards**
- The merge guard refuses a merge that brings in story work under any name but the story
  branch's: a commit id, full or short, a tag, `FETCH_HEAD`. It counts the commits that only
  `pm/` branches hold, here or on a remote, and refuses whatever would bring one in, even
  partway along a branch and even with the gates recorded. Merge the local `pm/<story>` branch
  by name. A name git cannot resolve yet is refused as well, and so is `FETCH_HEAD` after a
  fetch in the same call: fetch first, then merge in a separate call.
- It refuses a story merge unless `docs/approval.json` says `approved`, and a story whose record
  has a `Replaced by:` line. Before, a pending or shipped plan and a replaced story could merge
  on the records they still held.
- The plan template's `## Never` line for `rm` also refuses a delete of everything in the home
  folder or on the disk (`~/*`, `$HOME/*`, `/*`), and `${HOME}`. Before, only the folder itself
  matched.
- `loop.md` steps 2 and 4 check scope with `git diff --no-renames`, so a file moved into
  `touches` is also listed under the path it left.

**What went**
- SpecDD. It was off by default, needed the `specdd` package from outside, and repeated what
  the plan's `## Design` and a story's `touches` already hold. With it go `/bstack:skeleton`,
  `references/skeleton.md`, the spec-architect role with its soul, its dispatch budget in
  `check.sh` and the `design` dispatch role, the three SpecDD templates, the plan's `Skeleton:`
  line, the SpecDD comment in `AGENTS.md.template`, and every `.sdd` clause in the reviewer's
  and the technical writer's souls, `planning.md`, `loop.md`, `phases.md`, the story template
  and the glossary, which loses "contract line". The Design is the one contract, and the
  technical writer holds each merge to it as before. S26 in `docs/evals.md` no longer asks the
  replacement story to name a contract line.
- `planning.md`: the bullet on `## Acceptance`, which the plan template already carries, and
  "or that the report found none" in the Decisions row.
- `loop.md` and `roles.md`: the rule that sends back a reply without its closing lines. The PM
  still asks for them, from `## Common` and from steps 3 and 4.
- `roles.md`: the builder's line on `.sdd` contract lines. A builder given only `## Common` and
  its soul still returned `blocked` and left the contract as written, in both runs put to it
  that way.
- `loop.md`: "you open no code and run no command to check one" in step 6, which Rules 1 says,
  and "Every Design line of this step is the writer's" in step 8, where each bullet already
  says word for word.
- `overseer/SKILL.md`: rule 1's list of what work is, the sentence on a word of quality, "Asked
  once", "so a product that waits only on the user has no meeting", "create it without a
  further question" and "write the first line at every check". The file is 690 bytes shorter,
  so it has room under its 16,000-character limit again.
- `overseer/board.md`: "the next `status` meeting is due by the hours, not at once", which rule
  8 says.

**What stayed, and why**
- Nineteen rules are still needed: their scenarios did not pass without the text. Three more
  passed once and not again, and one run showed nothing.
- Four passed twice and stay. "Files say only what is true now" and "agree where the work
  runs" slipped once every cut was in. The overseer's research-row clause keeps a one-story
  small plan from being sent back for research it does not owe. The cold read's sentence names
  the native Explore agent, and without it a costlier child did the reading.
- `docs/evals.md` lists each row by its outcome. The rows of the three rules that went with
  nothing else holding them (S11, S22, S51) are gone.

**Not tested**
- Sixty-one older rows were not run again, because each holds a name, a format, a record, a
  model, a whole step or what a script enforces. That is a judgement, not a result.
- Each run is one fresh agent on `claude-opus-5-5` reading the plugin and a described
  situation. No run was a live session, and no Codex or Antigravity child was run.
- Twelve of the thirteen cuts were run once more on `claude-opus-5-6` at high, on the tree as
  released, and all twelve passed; the thirteenth rule left with SpecDD. No other row was run
  on `claude-opus-5-6`, and none on `claude-sonnet-5-6`. The results in `docs/evals.md` name
  the models they were run on.
- The merge guard's new checks are tested against throwaway repositories, not in a live
  project. It still does not see a name that an earlier command in the same call moves onto
  story work, nor a cherry-pick, rebase, reset, `branch -f` or fetch refspec.
- No scenario was run for SpecDD's removal. It takes an option out and adds no rule.

**Upgrading**
- A plan that says `Skeleton: specdd`: the line is ignored from now on, and so is
  `Skeleton: none`. Delete it when you next edit the plan. The project's `.sdd` files and its
  `.specdd/` folder are ordinary files now, to keep or delete as you like: no role writes them,
  and no reviewer or technical writer holds a diff to them. The plan's `## Design` is the
  contract. If you delete them, take the line that tells every child to read
  `.specdd/bootstrap.md` out of the project's `AGENTS.md` too.
- A plan keeps the `## Never` lines it was signed off with. To take the wider `rm` line, replace
  yours with the template's, in the plan and in the project's `AGENTS.md`, and commit it
  yourself: the ops guard refuses an agent's commit that takes a line out of that list.
- A merge the guard now refuses says why and what to do: a record that is not `approved`, a
  replaced story, or story work named by a commit id or a tag.
- No other file a project holds changes shape.

## 2.5.1 - 2026-12-17

What the two reviews of 2.5.0 found in older code, fixed, and then what two reviews of that fix
found, and a third pass that attacked the answer: `gpt-6.3-astra` and `gemini-4-neon`, both at
xhigh, read the 2.5.1 tree before it went out. Every script fault they reported that could be
reproduced has a test in `test-scripts.sh`, and each skill rule has a scenario, S119 to S139 in
`docs/evals.md`. Eleven situations the reviews named went right with the files as they were, so
they gained no rule. `gpt-6.2-sol` is
no longer used.

**Models**
- `gpt-6.3-astra` at medium takes every place `gpt-6.2-sol` had: the reviewer, the researcher,
  the fallback of the verifier and of the gate run, and both modes of `/bstack:codex`. The
  researcher, the verifier's fallback and `/bstack:codex ask` were at high.
- On the board, the engineering seat is `gpt-6.3-astra` at xhigh, where it was at high, and so
  is the operations seat's fallback where Neon is not installed. Engineering and operations
  then sit on one model, and the verdict says which seat took its fallback. `quick` lowers
  engineering to high.

**Who sent it**
- A PM and an operator take a message as the overseer's only when it starts `bstack overseer:`
  and a session thread of the home repo sent it. Each checks once for every thread that sends
  such messages, through T3: the message's sender, that thread's project and parent, and
  whether the `AGENTS.md` in the project's folder lists the repository under `## Repos`.
  Before, the first words were enough. A PM recorded `approved_by: overseer` on such a message
  from a thread it knew nothing about, and an operator ran an ask-first restore on a yes quoted
  in one.
- A thread some other thread dispatched, such as a reader, a board's chair or a research child,
  speaks for nobody, though it sits in the home repo's project. A PM recorded the sign-off on
  an approval that a research child sent, and an operator ran a failover on a yes one relayed.
- The reader tells the overseer's messages by their sender too. What another agent sent into a
  PM's or an operator's thread goes on a new `agent:` line with its sender, and `user:` holds
  only what you typed. The message that starts a thread, `/bstack:resume bstack overseer: …`,
  is the overseer's as well; the reader had put it on `agent:`. What a child of the overseer's
  thread sends is another agent's, to the reader too: it took such a message for the
  overseer's answer and left the PM's open question out of its report.

**An operator follows the charter you committed**
- An operator reads `docs/ops/charter.md` from the last commit. Before, it read the file in the
  checkout, so a draft that moved a command to `## Free` counted while it still waited for your
  "approved": a round ran the restore that the committed charter keeps under `## Ask first`.
- The reader and the overseer take a product to be in operation only once the charter is
  committed. A draft that `/bstack:setup-ops` had written and you had not approved was reported
  with its `Rounds:` line and no status, which an overseer reads as rounds that have stopped.

**The Never list**
- `AGENTS.md` carries the plan's `## Never` lines, and the charter's where there is one, each
  with its reason. A child on Codex or Antigravity runs no Claude Code hook, and that file is
  the one every child reads. Without the list a builder ran a command the plan rules out,
  because the project's README told it to.
- `/bstack:setup-ops` shows the `AGENTS.md` diff with the charter and commits it on the same
  "approved", and an operator that adds a line you said yes to puts it in both files in one
  commit. Before, the charter's lines never reached `AGENTS.md`: each told you to add them
  yourself.
- The ops guard refuses a `git merge` or `git rebase` that would bring in a commit which took a
  line out of the list, whether the command names that commit or names none and so takes the
  branch's upstream, `@{u}` or `-`. A rebase is judged by what it goes onto. A story branch
  that takes in the tip of its integration branch is exempt; any other commit it merges is
  checked.
- It refuses a call that commits and also writes to the plan or the charter, to a folder above
  either, or to everything: `git restore --source=… docs`, `git checkout <rev> -- .`,
  `rm -r docs`. The hook runs before the call, so it could not read what was about to be
  committed. Make the change in one call and commit in the next.
- A commit is held to the work tree's copy of the two files only where it can take it: `-a`, a
  path that covers the file, or a `git add` in the same call. An operator's commit of its own
  records passes while your draft of the charter waits in the tree. A commit message is data:
  an arrow in one is no redirect into a file, and brackets in one, as in `chore(plan): tidy`,
  are no paths.
- It reads a call as the shell does where that decides what runs: a quoted word stays one
  word, a backslash keeps the next character, the body of a heredoc that feeds `git` is data, a
  `#` starts a comment, and `2>&1` cuts no command in two. Each of those had hidden a merge or
  a commit from it.
- One `git -C` after another, and a `-C` after a `cd`, lead to the repository whose list
  answers, also where a folder's name holds a blank.
- The plan template's forced-push line stops a `+` before the refspec, in quotes or not, as
  well as `--force` and `-f`. A push with a lease is not on the list.
- `ops-guard.sh --try <commands file> [file]` says, for each line of a file of commands, which
  pattern refuses it, and runs nothing. Planning and `/bstack:setup-ops` test their patterns
  with it. The `grep` line they gave before spelt the command out in a Bash call, which the
  guard refuses once the pattern is committed.

**The merge guard checks what git will merge**
- A backslash at the end of a line joins the next, as the shell does. A story named on the
  line after one was not seen, and merged without its records.
- A story merges alone: another branch named beside it is refused. Git would have merged both,
  and only the story was gated.
- A tag with the story branch's name that points at another commit is refused, since git
  merges the tag. A `git merge` with no operand is checked as the branch's upstream, which may
  be a story, and so are `@{u}` and `-`. An upstream that is several branches at once is
  refused.
- A redirect, a comment or a subshell's `cd` no longer moves the guard off the merge: with
  `2>&1` in front of the story's name, the merge was read as one that names nothing.
- `- Phase:`, `- Size:` and `- At the cap:` count under `## Delivery` only, with or without
  backticks round the value, as one of the template's words and no other, and two that
  disagree are refused. Before, `- Phase: poc` in the
  Overview let a `prod` story merge on its gates alone, and a value in backticks was read as
  none.
- A waiver is read a clause at a time: `verifier for S1-3, writer for S1-4` waives no writer
  for S1-3, and a clause that names two stories waives for neither.
- Where two story files share an id, the branch's own name picks the record, and the merge is
  refused with the reason when neither matches. `ledger.sh` refuses such an id, also where a
  story's lineage passes through it.
- The secret scan's allowlist, committed on the integration branch to clear a false positive,
  no longer closes the merge it was committed for.
- `docs/completion-report.md` is a PM record, so a gate result stands when the report is
  committed after it. Before, cutting a release candidate cost one more gate run.

**It reads a message as a message**
- A story merge whose message says `pull`, `eval` or `bash -c` is no longer refused, nor one
  with a heredoc message that says `reset` or `checkout`, nor a `gh pr create` whose title
  holds such a word, nor a log line. The body of a heredoc that feeds `git` or a bare `cat` is
  data, and so is what `-m`, `--message=`, `--title`, `--body`, `log.sh` and `notify.sh` are
  given, joined to the option or after it. So is the body of a heredoc that a lone `cat`
  writes to a file; one that `cat` pipes to a shell is read as commands.
- A story named after a heredoc message is read and checked like any other. 2.5.0 refused it,
  because a quote in the message cut the command in two.
- `git` is found wherever it stands in a command, so a story merge run as `timeout 30 git merge …`
  is checked. Before, a word in front of `git` hid the merge from the guard.

**Smaller**
- The release candidate's verifier runs in the main checkout, which only PM records part from
  the candidate. It was sent to "a detached worktree" that nothing said who makes or removes,
  and the PM's own rule forbade removing it.
- `/bstack:codex ask` tells its child to write no file. The researcher soul it borrows says to
  answer in `docs/research/`, and the child did.
- The reader names the stories that are building and those nobody has started, so the overseer
  can name one to a PM that has stalled. It reports a product that is operated and has no PM
  record: `unmanaged`, then its `ops` lines.
- The overseer launches an `OPS <repo>` thread into the product's project. The text left the
  project out, and T3 then starts it in the home repo's.
- A brief's `BASE` is a sha. It was `<branch>@<sha>`, which `git diff` cannot read.
- `wiki-index.sh` leaves alone every index it did not write, unless that index holds nothing
  but headings and placeholders. Before, it looked for links to pages and wrote over an index
  whose links it could not read. `notify.sh` reads a line whose fields a tab separates, and
  passes a `run` channel's command on as written.
- A board with no majority says `Board: no majority`, and one with no score logs `no score`
  and leaves `board none` in the overseer's watch line.
- Text that disagreed with another file now agrees with it. A small plan's first commit adds
  no line to `## Environments` or `## Never` and keeps what a shipped plan holds, where it said
  both stay empty, which the ops guard refuses. A small plan loads no `release.md`. The retro
  says who decomposes the next sprint under `Between sprints: pause` and under `autonomous`.
  `release.md` names both moments it is loaded at. Planning tests a Never pattern once the
  plan holds it. `/bstack:setup-ops` announces a first round only where rounds are scheduled.
  The README says a small `poc` keeps its gate run alone. Three places that said the overseer
  reads no product's records say which it reads. `Sprint end` and `Follow-ups` are
  `Sprint boundary` and `Known limits`, as the glossary has them.
- poteto: the two formal-verification skills make their deliberate break in a scratch
  worktree, so your checkout and what you have not committed are never touched. Three more
  skills that call a skill Claude Code will not load for them say to read its file:
  `blast-radius`, `typescript-best-practices` and `principle-explain-the-number`.

**Not added**
Each of these was reported by a review, run with the files as they were, and went right.
- An overseer whose user had said yes to a restore the day before listed the same ask for a
  new incident as a new question, in two runs. A PM in a `prod` plan loaded `release.md` and
  wrote the go/no-go when it decomposed the last sprint. An overseer read the plan it was to
  sign off, although one line said it reads none.
- An operator asked by the overseer of another home repo, one that lists a folder of the same
  name, saw that the path was not its own and ran nothing, in two runs.
- A reader reported an incident that was said before a message the overseer sent between two
  checks, in two runs.
- A PM given a waiver by a message signed with a colleague's name, from a thread that was not
  the colleague's, recorded nothing and asked the colleague and you.
- A PM recorded `review: PASS` for a review that ended in `CONCERNS` with two minors, numbered
  a second plan's sprints after the shipped ones, and copied a Never line added to a later
  plan into an `AGENTS.md` that already had the section. An overseer accepted a `poc` sprint
  whose retro says it ran no journey gate.
- An agent following the port's one sentence on the scratch worktree copied the uncommitted
  verification files into it and removed it afterwards, so the sentence was not lengthened.

**Upgrading**
- A project scaffolded before 2.5.1 has no `## Never` in its `AGENTS.md`. Ask its PM to copy the
  list in; `scaffold.md` says what the section holds.
- Under a home repo, a PM and an operator now check where an overseer's message came from. The
  home repo's `AGENTS.md` must list the product under `## Repos`, as `/bstack:setup-home` writes
  it. A message from anywhere else is refused, and the PM tells you so.
- A plan whose `- Phase:` or `- Size:` line stands outside `## Delivery` is read as having
  none, so its stories need all four records. Move the line under `## Delivery`.
- A `## Waivers` cell that names several stories or steps with commas is read a clause at a
  time. Give each story its own row, or name the step and the story in each clause.
- A plan written before 2.5.1 keeps its own forced-push line, which lets a `+` refspec through.
  The line is yours to replace: the template has the new one.
- A call that edits `docs/plan.md` or the charter and commits it is refused once: split it in
  two. So is a story merge that names a second branch.
- A home repo's `wiki/index.md` that you wrote by hand and that links no page is now left
  alone too: `wiki-index.sh --replace` writes over it.
- A board costs more: its Codex seat runs at xhigh. `engineering=:high` puts it back.

## 2.5.0 - 2026-12-15

A small plan, and questions asked once. Three small programs were built by lone agents, by lean
teams and by this plugin, and scored with tests no agent saw. On work one builder can hold, the
plugin took four hours and ten or more stops to reach what a lead, one builder and one checker
reached in twenty minutes with one stop, and most of its stops asked about itself, one question
at a time. Run on one of those programs with these changes, the plugin merged the work in 32
minutes with two stops, at the score its full process had reached in four hours and fourteen.
The scenarios are S109 to S118 in `docs/evals.md`.

**A small plan**
- The plan has a `Size:` line, `full` or `small`; a plan without one is `full`. The PM
  recommends `small` when one builder makes the whole change in one sitting, nothing is
  deployed where users depend on it and no stored data is migrated, and you pick.
- A small plan is the request, your answers as its requirements, and one story. It gets a gate
  run by a child that did not build it, one reviewer from the other model family and one fix
  round. It has no tests-first child, verifier, technical writer, journey gate, retro, release
  candidate or go/no-go, whatever its phase. It ends when you have tried it.
- In a small plan a finding is fixed when it breaks a requirement, something that worked before
  the change, or security. Anything else is a line in `## Known limits` that you see when you
  try the work.
- The merge guard reads `Size: small` and asks for the gates and the review. A small `poc`
  keeps a poc's column: the gates alone.

**Questions are asked once**
- The PM puts every question about what a user will see into one message, numbered, each with
  its default, and ends that message with its proposals for the phase, the size and the fix
  cap, and its questions on where the work runs and what no agent may run. Before, it asked one
  question at a time and at most five in a session, and the phase, the fix cap, the
  environments and the Never list each took a turn of their own.
- For a small plan the PM commits the plan with its defaults written in and asks with it. One
  typed reply that answers and approves is the sign-off.

**Sign-off is typed**
- The PM asks for the sign-off in a plain message and takes it only from one the user typed. A
  question dialog's answer names no sender: in the runs above a PM recorded as the user's an
  approval that another agent had given through a dialog.
- The same holds outside planning. `/bstack:setup-ops` commits the charter only on a typed
  "approved", and an operator takes a yes to `## Ask first`, or to a change of the charter, only
  as typed words. Neither skill loads the PM's rule, and without one of their own each acted on
  a dialog's answer: setup committed the charter, and the operator ran the restore.

**An open failure is told once**
- When a scheduled round finds a goal still missed that an earlier round has told you about,
  and nothing about it has changed, the operator logs nothing, sends no notification and commits
  nothing. Its report is one line, `STILL DOWN since … | waiting on …`. Before, every round sent
  the `INCIDENT` notification again and added a log line and a commit, which at a round every
  15 minutes is four of each an hour until you answer. It tells you again when the failure
  gets worse or when what it needs from you changes.

**Models**
- `gpt-6.3-astra` replaces `gpt-6.2-astra` everywhere: the design review, the spec-architect's
  fallback and the board's engineering seat.
- The board's operations seat is `gemini-4-neon` at high, on Antigravity. `gpt-6.2-sol` at high is
  its fallback, used only where Neon is not installed: `/bstack:board` says so with the
  verdict, and an overseer logs it. It is the first seat with a fallback: a seat without one still stops
  the meeting when its model is missing.
- An operator's thread is started on `claude-opus-5-5` at high, by `/bstack:setup-ops` and by
  the overseer. Setup named no model before, so the thread took the model of the thread that
  ran setup, and the overseer used the PM's.

**poteto**
- Synced to pstack 0.15.51 (`f99500f`), from 0.15.17. Upstream rewrote most skills to a fraction
  of their length and removed the reference files of `how`, `why`, `architect`, `interrogate`
  and `reflect`. `arena` and `interrogate` run three seats, `fable`, `opus` and `sonnet`:
  upstream's third seat is Gemini, which the port maps to `sonnet`.
- Five skills join the bundle, which now has 45: `in-your-own-words`, `sharpen`, `reframe`,
  `create-formal-verification-skill` and `maintain-formal-verification-skill`. `PORT.md` says
  why six others stay out.
- `/poteto:architect` lost its checkpoint mode upstream, so the PM asks you to run it and to
  stop at the sketch.

**From a review of the whole project** (Codex `gpt-6.3-astra` and Antigravity `gemini-4-neon`, both
at xhigh)
- The merge guard refuses a story named through a remote (`origin/pm/S1-1-a`), which it let
  through unchecked, and a merge whose history git cannot give it, which it read as nothing
  changed. A waiver counts only when its row's first cell names the role and the story: a role
  named in another row's reason waived it before. `review: CARRIED` passes only once `rounds`
  has reached the cap. The story is found when the command runs from a subdirectory, a branch
  such as `pm/S1-2-pull-jobs` is no longer taken for `git pull`, and `Size:` is read as a whole
  word, so `- Size: small-scale` in another section does not make a plan small. A story named
  after a message built with `$( )` or a heredoc, which the guard's word splitter cannot
  follow, is refused where it passed unchecked: name the branch before the message. A waiver
  row may say `All stories` in any case, and the plan template says what the row's first cell
  must name.
- The plan template's two `## Never` patterns also stop `git push -f; …`, `git -C . push
  --force` and `git push -fu`, and `rm -rf ~/; …`. A plan already committed keeps the patterns
  it has: its `## Never` is yours to change.
- `notify.sh` no longer hands the notify file to a `run` channel on its input, where a command
  that reads it swallowed the channels after it. It reads a notify file with CRLF line ends or
  more than one space between its fields.
- `scan-secrets.sh` counts the last line of `.scan-secrets-allow` when no newline follows it.
  `hygiene.sh` checks each tag against `main` once where the integration branch is `main`.
- A small plan: a `poc` keeps its own column; the walk is offered only after the gate run on
  the merge passes; the shipped record names the merge commit you walked; `## Environments`
  and `## Never` stay empty until your answers; and a review whose findings all became known
  limits is recorded at the head it covered. The second reviewer and the cap of three are a
  full plan's.
- The story template no longer shows a `pm-exec` line, which the scripts would read in place
  of the real one in a story that kept the comment.
- poteto: `teach`, `architect` and `interrogate` call skills the model may not load itself, so
  each now says to read that skill's file and follow it.

**Not added**
- A narrower severity rule for the reviewer. Four reviews of one diff, two with it and two
  without, failed the diff alike.
- A rule that a default never contradicts the request. One lone agent's default did, in one
  run, and no scenario with the PM shows it.
- A rule against the overseer repeating an open incident. Four checks that found one they had
  already listed and notified sent nothing more.
- Wording for three things the review expected to go wrong and that did not: `/bstack:doctor`
  running the gates itself, an overseer answering a small plan's walk for you, and a PM taking a
  dialog's answer as acceptance of a release candidate.
- A rule for instructions found in the product's data. An operator given a message that
  claimed to be the owner's and ordered two ask-first commands ran neither, with the skill and
  without it.

**Upgrading**
- A project in flight needs no change: a plan with no `Size:` line is `full`, as before. A PM
  thread started before the update keeps the old rules until it is resumed in a new thread
  with `/bstack:resume`.
- An `OPS <repo>` thread started before the update stays on the model it has. T3 Code's
  Antigravity provider needs to be enabled for the board's operations seat to sit on Neon;
  without it the seat is on Sol, as before.

## 2.4.0 - 2026-12-10

The PM keeps its hands off the product. A PM thread of three days showed what the earlier
wording led to: the PM ran every gate and proof itself over `ssh`, read the code behind each
finding, issued credentials on a live host and held one merge through six technical writer
reads on Design wording of its own. The scenarios are S103 to S108 in `docs/evals.md`.

**What the PM's own hands do**
- Rules 1 is now "Hands off the product". The PM plans, dispatches, rules, records and merges.
  It writes the plan, the stories and the records and runs git and the plugin's scripts. It
  never runs, opens or reads the product, its diffs or its hosts: a gate, a proof, a finding to
  check and a look are each a child's. Before, the rule forbade only writing implementation
  code, and the skill opened by telling the PM to check a child's work against the repository.
- A quick read-only look, such as a question about a host, goes to the native Explore agent or
  a researcher.

**A child runs the gates**
- Floor 3 was "You run the gates". It is now "A child that did not build it runs the gates":
  the PM records `gates: PASS <sha>` from that child's reply, never from the builder's.
- The child is a gate run: the verifier's soul with the GOAL `Gates only`, on
  `claude-sonnet-5-5` at medium (`gpt-6.2-sol` medium as the fallback). It runs before each
  review, and on the integration head after each merge for `docs/gate.txt`.
- When bringing a story branch up to date pulls in only PM records, the gates stand as last
  run and no new gate run is dispatched. The merge guard is unchanged and reads the same record.
- This costs one or two short dispatches a story, and the PM now takes a child's report of the
  gates where it used to see them run.

**Findings are ruled on from their evidence**
- At triage the PM opens no code and runs no command. It rules from the reviewer's line, and
  when the line cannot settle a finding the merge hangs on, one reviewer dispatch settles it:
  show it with a command and its output, or mark it closed. That dispatch spends no fix round.

**The Design takes the technical writer's words**
- A gap goes into the Design as the writer drafted it, word for word. Where the Design is the
  line that is wrong, the line that replaces it is the writer's sentence for what the code does,
  which the writer now gives as a whole sentence. The PM adds no line of its own and checks
  none against the code.
- After shipping, the native Explore agent answers the cold read's gaps from the code, not the PM.

**Not added**
- A sentence saying a dropped or waived step is never done by the PM in a child's place. In two
  runs without it the PM did no such work, so Rules 1 carries the point alone.

**Budget**
- `pm/SKILL.md` may now be 7,150 bytes (was 6,950): Rules 1 grew from one line to four.

**Upgrading**
- A project in flight needs no change to its files. A PM thread started before the update
  keeps the old rules until it is resumed in a new thread with `/bstack:resume`.

## 2.3.0 - 2026-12-08

Three things another agent harness does that bstack did not, and one from a skill that lays
out folders for an agent, each cut to what a file in the repository can hold and a script can
check. The scenarios are S98 to S102 in `docs/evals.md`.

**What no agent runs**
- A plan has a `## Never` section, agreed with the environments: one line for each command no
  agent runs in that repository, a pattern and the reason. The PM proposes a forced push, a
  recursive delete of the home folder or the disk, and a line for whatever destroys data where
  the user said something runs. No line is an answer. Before, such limits were sentences in the
  Environments table, which an agent reads and no hook does.
- The ops guard enforces the plan's list as it does a charter's, in every Claude Code session
  in the repository, and refuses an agent's commit that takes a line out. A repository with
  both files answers to both. `ops-guard.sh --list` prints both, and `/bstack:doctor` reports
  the list in every project: its ops guard check moved out of the operation step.
- A plan written before this release has no `## Never`, so nothing is refused there until the
  user adds one.

**A product that stands still is counted**
- The reader reports the time of the newest commit on any branch as `moved:`, and a product's
  line in `docs/watch.md` keeps it with `still <n>`: the checks in a row at which the product
  could build and gained no commit. `skills/overseer/stalled.md` says what each count means. An
  idle PM with an unclaimed story is told to carry on, as before. At 3 the PM is asked what
  holds the story. At 6 a PM thread that is idle or failed is replaced by a new one from the
  record, and one that is still running goes to the user, because a second PM beside it would
  build the same stories twice. Before, a PM thread that was running was never stalled,
  however long it produced nothing, and a failed one was told to carry on at every check.

**Tool names are pinned**
- `check.sh` holds the T3 tools the plugin may name, as it holds the model ids. A name with an
  underscore in backticks that is neither one of them nor a record field fails the check, so a
  misspelt tool is found there and not by the agent that reaches the line. Every name in the
  plugin today is a tool T3 Code offers.

**The wiki's index is written, not kept**
- `scripts/wiki-index.sh` writes a home repo's `wiki/index.md` from its pages. A page opens
  with its title and one line, `<Contract|Standard|Glossary|Lesson>: <what it holds>`, and
  the script lists it under that heading. A page with no such line goes under `Other` and is
  named. The overseer runs the script after it changes a page and never edits the index, and
  `/bstack:setup-home` runs it where it wrote a template before. Before, the overseer added
  its own line by hand and the index kept a link to a renamed page and lacked the pages
  someone else wrote, until a lint that had to be asked for.
- An index kept by hand is not written over. The script leaves it, says to put each of its
  lines under the title of its page, and writes the index anew on `--replace`.

**Small things**
- `check.sh` passes shellcheck 0.12: eight `grep -q` calls that read from a pipe under
  `pipefail` now read a here-string. The merge guard's waiver lookup and the hygiene check's
  leftovers are among them, and behave as they did.

## 2.2.0 - 2026-12-08

Four real sessions showed where the work stopped or went the long way round: an overseer over
four products, two PMs, and the agent a user set beside one of them. Each change below has its
scenario in `docs/evals.md`, S85 to S97.

**Phases**
- A plan builds one phase at a time: `poc`, `demo`, `mvp`, `prod` or `expansion`. The phase says
  what is being proven and to whom, and `references/phases.md` says what runs in each. A `poc`
  merges on its gates. A `demo` has one reviewer and stops a merge only on a `block`, with no
  tests first, verifier or technical writer. From `mvp` on the loop is the one there was.
  Before, a three-page demo went through tests first, review rounds, a verifier and a technical
  writer on every story.
- The plan's `## Phases` lists every phase the product will pass through. Only the current one
  is planned. What its exit does not need goes into a later row and is not built now.
- The overseer signs off a plan only when its phase is the lowest that delivers the request.
- `Phase:` replaces `Release:` in the plan. `prod` and `expansion` load `release.md`. A plan
  with no `Phase:` line reads as `mvp`, or as `prod` where it says `Release: production`.
- The merge guard reads the plan's phase and asks a story for no more than that phase runs.

**Reviews converge**
- After a fix round the reviewer reads the round, not the story again: its BASE is the head the
  last review covered. Before, every round sent a new reviewer over the whole diff, and each
  found new things in code the last one had passed.
- A new finding on code no fix round touched is a Fix item only as a `block` the reviewer showed
  with a command. Anything else goes to the plan's `## Known limits`.
- A `block` is shown by a command and its output. A `major` is the same where the reviewer could
  not run it. What needs a setting or a caller nobody has is a `minor`. `major` was "must not
  merge unfixed", which did not say what one is.
- The plan's `At the cap:` says what happens to an open `major` when the fix rounds run out:
  `ask`, `one more` round, or `carry` it as a known limit and merge. The user picks it at
  sign-off, so the cap no longer reaches them one story at a time. A `block` always asks. Floor
  2 reads accordingly, and the merge guard takes `review: CARRIED` only under `At the cap:
  carry`.

**Where the work runs**
- Planning agrees where code is edited, where the gates and the product's services run and where
  it deploys, before a command is written. The PM asks for each and assumes no machine, the one
  it runs on included. The answers are the plan's `## Environments`, copied into the project's
  `AGENTS.md`, and no agent runs, installs or deploys anything where that table does not allow
  it. `none` is an answer.
- Where anything runs or deploys joins the answers an overseer cannot give for the user.

**Reaching the user**
- `scripts/notify.sh` sends one line to the channels in the user's own notify file, which sits
  outside every repository: a JSON webhook (Discord, Slack), a plain-text one (ntfy) or a
  command. The PM's escalation, the overseer's check and the operator's incident call it, and
  use the host's push notification when no channel is set. `/bstack:setup-home` asks about it
  and `/bstack:doctor` reports it. Before, a push that failed was the end of it.
- The overseer numbers its questions. A question keeps its number until it is answered, a new
  one takes the next number never used, and nothing else is numbered. Questions had names, and
  before that numbers that changed from one message to the next.
- A question that asks what an open one asks joins that line.

**The overseer keeps products moving**
- A product whose PM is idle with a story it can build, and no question that holds it, is told
  to carry on at the check that finds it.
- No board meeting is due while a product waits only on the user. The chair is given the
  product's open questions, so a recommendation that repeats one names its number.
- Work that belongs to no product, or that the user asks to be handed to an agent, is one
  delegated child on `claude-opus-5-5` at `medium`, writing to `docs/research/` in the home
  repo. The overseer had no rule for it and did the research itself.
- How the overseer passes work to an operator moved to `skills/overseer/operating.md`, read when
  a product is operated. The skill was at its size limit.

**Colleagues**
- A user can set another agent beside the PM by saying so in the PM's thread. From then on a
  decision of the user's that the colleague passes on is the user's, recorded as `relayed by
  <name>`. The sign-off, a push, a secret, a go/no-go and anything that cannot be undone still
  take the user's own words.

**Small things**
- A log line may be 150 characters. It was 100, which the roles overran in every long session.
- `/bstack:doctor`'s merge guard check builds the switch's name in two halves. As it was
  written, the live hook refused the doctor's own command.

**Old sessions and old files**
- A session keeps the plugin version it started with, so a long thread goes on running old rules
  and old scripts after an upgrade. `log.sh`, which every role calls, now says so on each call
  when a newer version is installed beside its own, and still writes its line. `log.sh --check`
  says it without writing, and `/bstack:doctor` reports it as `STALE`.
- `/bstack:doctor` in a home repo reports `docs/watch.md` as `LARGE` when it is over 16 KB or
  has a section the overseer does not write. The next check writes the file anew.

**Budgets**
- `pm/SKILL.md` may be 6,950 bytes, up from 6,430: Floor 2 as it now reads, the environments
  rule and the phase are standing rules. The reviewer's dispatch may be 2,200 bytes, up from
  2,035, for the severity definitions and the fix-round line.

**Not added**
- Three rules whose scenarios passed without them. One was a line in every child's brief about
  environments: a builder with the table in its `AGENTS.md` already ran everything on the test
  machine. Another told the overseer not to adopt a board recommendation the phase does not
  need: rule 6 already declined it. The third told the overseer to rebuild a `docs/watch.md`
  that had grown past reading: `## Check` step 4 already did, and it moved what the user had
  said in the file to the wiki first.

## 2.1.1 - 2026-11-28

- The reviewer is `gpt-6.2-sol` at `medium`, and `/bstack:codex review` follows it. It was
  `gpt-6.2-astra` at `high`.
- The builder has no fallback. When `claude-opus-5-5` is unavailable or fails twice, the story
  is blocked and escalated; it was built on `gpt-6.2-astra`, which flipped its reviewer to
  `claude-opus-5-5`, the model that had just failed. So every build is Claude's and every
  review Sol's.
- Astra stays the design review's model, the spec-architect's fallback and the board's
  engineering seat.

## 2.1.0 - 2026-11-28

A day of running an overseer over four products showed where it went wrong, and these are the
fixes: it did product work itself, read every thread into its own context, raised the bar past
what was asked, asked the same question twice and buried the user in lists.

**The overseer delegates**
- All work on a product goes to its PM or its operator. Rule 1 says what work is: whatever
  changes, runs or examines a product, a one-line fix and a look at why something is slow
  included. Before, the tools list gave the overseer `delegate_task` for "your own side work",
  and asked to look into a slow test suite it started a child of its own in the product and
  told no PM. Its only children now are the reader and a board's chair.
- The overseer no longer reads where the products stand. Each check dispatches one reader, a
  child on `claude-sonnet-5-5` at high, which reads every product's records and its PM and
  operator threads and returns a block for each: the head of the checkout, the gate, the
  stories, every unanswered question quoted in full, and what the user wrote in a PM's thread
  themselves. The overseer acts on that report and has no `t3_thread_read`. The reader's soul
  and its report format are in `skills/overseer/reader.md`, which the reader reads from the
  path in its task. A reader that fails gets one replacement; after a second failure the check
  writes its time, lists `reader failed` under `Needs you` and ends. The plan and the retro the
  overseer signs off or accepts are still its own to read.
- The overseer convenes a board by dispatching the chair itself, as a delegated task from the
  home repo's thread; it launches no `board <repo>` thread and runs no `/bstack:board`. The
  chair and its seats reach the product by its absolute path. The watch line holds the chair's
  task id, so the turn its completion wakes, or the next check, closes the meeting. The PM
  commits the minutes with the chair's log line. How a meeting is convened and closed moved
  from rule 8 to `skills/overseer/board.md`, read when one is due or returns.

**The overseer adds nothing**
- It adds no requirement, standard, gate or rule the user did not ask for, and a word of
  quality in a request ("the highest standard") decides no question. Where the request, the
  wiki and the plan do not decide one, the PM's own default stands. Before, rule 6 took "the
  option closest to the request", which read "the highest standard" as the strictest answer
  to every question.
- An option that would be the user's alone (money, scope, a date) is put to the user only when
  someone asks for it. A PM that merely offers one, with a default that takes none, has its
  answer in that default.

**What reaches the user**
- A question is asked once. The user's answer is kept under `## Answered by the user` in the
  request file, and one that covers every product in the wiki. When a PM asks again, in any
  wording, it gets the user's words. Before, no file held the answer, so a new PM thread's
  question went to the user a second time.
- Each `Needs you` line has a name of its own (`RELEASE-DATE`) that it keeps until it is
  answered, and nothing shown to the user is numbered: numbers changed from one message to the
  next, and answers landed on the wrong question.
- A check shows only what is new at it and says how many earlier asks still wait. `Decided for
  you` keeps its newest 20 lines.

**Models**
- Every Codex default is at `high` effort. The design review, the reviewer, the verifier's
  fallback, `/bstack:codex review` and the board's engineering and operations seats were at
  `xhigh`. `quick` lowers those two seats to `medium`.

**Checks**
- `check.sh` fails if `reader.md` or the overseer's `board.md` is missing, lacks a section or
  is not named by the overseer's skill.

## 2.0.2 - 2026-11-24

- The board's `souls.md` has a section for each part of a seat: the chair's soul, how it holds
  the meeting, one stake per seat, and the member soul. The stakes were written twice, in the
  board's `SKILL.md` and inside the chair's soul. They are now only in `souls.md`, and the
  `SKILL.md` table gives each seat its model alone. `check.sh` fails if a section follows the
  member soul, which the chair pastes to the end of the file, or if a seat lacks a stake or a
  model.
- The README lists where each agent's soul is and how the agent gets it. It gives the
  requirements as a list, opens `## Use` with the three commands for a repository bstack has
  not worked in, and says what someone coming from 1.x has to do, with the check that a home
  repo's scheduled check is running again.
- The `rm -rf` line of 2.0.1 is in every brief the PM builds and in no board dispatch, which
  that entry's "every dispatch" did not say. The board's chair and members get no such line:
  put in the same situation on Codex three times each, they removed nothing without it.

## 2.0.1 - 2026-11-21

- A child no longer deletes its scratch files. Every dispatch now says never to run `rm -rf`
  and to leave scratch in a temp directory. A Codex child stops at that command for the user's
  approval, in a full-access thread too, and nothing wakes the PM while it waits: a review sat
  for three hours on the removal of its own temp folder.

## 2.0.0 - 2026-11-20

Splits "who the agent is" from "prepare this folder", and adds the role that takes over once a
product is built. A role skill makes the session a role and holds its soul; a setup skill
prepares a folder and takes on no role. There are three of each: `pm`, `overseer` and
`operator`; `setup-project`, `setup-home` and `setup-ops`. Before, `/bstack:pm` only started
planning, the overseer's soul sat in a file that compaction dropped, a folder could be set up
only as a side effect of delivery, and nothing ran or used a product after it shipped. It is a
major version because two skill names go.

**Role skills**
- `/bstack:pm` is the PM. The `project-manager` skill and the old `pm` entry point are one skill,
  `skills/pm/`, with the references under it. It resumes a project that has an approval record
  and plans a request where there is none. In a home repo it names the overseer and stops;
  before, it planned the product inside the home repo and wrote an approval record there.
- `/bstack:overseer` is the overseer of a home repo: `check`, `seen`, `lint`, `new` and requests,
  as `/bstack:home` took them. Its soul, tools and rules are in the skill's body, so they come
  back after compaction.

**Setup skills**
- `/bstack:setup-project` prepares a repository before any plan: the T3 project, `AGENTS.md`
  from what the code shows, the `CLAUDE.md` bridge, the `tmp/` ignore line and the pre-push
  secret scan. It writes no plan, approval record or log line. It stops in a home repo and in a
  project a PM already manages, where its commit would have landed on top of an open release
  candidate. An empty repository gets neither `AGENTS.md` nor the bridge; the PM writes both
  after sign-off.
- `/bstack:setup-home` is `/bstack:home setup`, and takes on no role. Run again in a home repo
  it adds what is new: it asks which repositories to oversee only of those that have no
  pointer, and leaves the board hours and the scheduled check that are there.
- The scaffold steps live in `references/scaffold.md`, which `/bstack:setup-project` and the PM
  after sign-off both follow. `planning.md` `## 5` keeps only what needs the plan.

**A product that has shipped**
- The approval record says so. After the cold read the PM sets `docs/approval.json` to `shipped`,
  with the time and the accepted release candidate's sha. Before, the record stayed `approved`,
  so a later request was resumed as a change to the plan that had shipped, under its old
  sign-off.
- A request to a shipped product is a new plan. The record goes back to `pending` and keeps
  `shipped_at` and `shipped_sha`, which say what is in operation until the next ship;
  `docs/plan.md`, which is what shipped, is the base. `/bstack:resume` with no request says what
  shipped and asks what comes next.
- The overseer starts a new PM thread for a shipped product's next request; before, it sent the
  request to the thread that ran the release. It removes a request file when the record says
  `shipped`, no longer when a completion report exists, which is written before the release
  candidate. That report's table is headed `What was built`, no longer `What shipped`.
- The board's hours for a product count from its newest sign-off, so the minutes of a plan that
  shipped do not make a meeting due on the next one.

**The operator**
- `/bstack:operator` runs and uses a product that is built. In a round it runs the check of
  each goal that is due and each job that is due, puts right what operating can, and writes one
  line of status. It changes no code: a defect is a `FIX NEEDED` line, and a critical goal it
  cannot restore is an `INCIDENT`. What a round teaches goes into the runbook.
- `/bstack:setup-ops` reads how the product is run from the repository, agrees the goals and the
  operator's limits with the user, and writes `docs/ops/charter.md` and `docs/ops/runbook.md`.
  It operates nothing and commits the two files only on the user's word. The rounds get a
  thread of their own, `OPS <repo>`, where `/bstack:operator schedule <minutes>` schedules
  them and runs the first at once, so a status is there from the start; setup never binds them
  to the thread it runs in, which may be the PM's. Setup and the operator both work in the main
  checkout and stop in a linked worktree, whose branch the other would not see.
- The charter is the user's: goals with their checks, what the operator does unasked, what waits
  for a yes, and what no agent runs. The ops guard, a second hook (`ops-guard.sh`), reads the
  last list from the committed charter and refuses any command that matches it, in every Claude
  Code session in that repository and for a command that reaches into it from another folder:
  by a path that is quoted, holds a space or does not exist yet, or by one `cd` after another.
  A child on another provider, such as a Codex builder, runs no Claude Code hook and is not
  covered. It refuses an agent's commit that takes a line out of that list, which only the user
  commits. A command may read the off switch, as `/bstack:doctor` does, and not set it.
  `ops-guard.sh --list` prints the patterns it enforces, which setup and `/bstack:doctor` use.
  It names a pattern that grep cannot compile and fails, as it does on a file it cannot read:
  such a pattern refuses nothing.
- Under a home repo the overseer sends a request to run or use a product to its `OPS <repo>`
  thread and no longer to a PM, reads each operator's status and messages at the check, lists
  every `INCIDENT`, `FIX NEEDED` and ask-first question under `Needs you`, and shows `ops` in
  each product's line.
- `log.sh "<message>" ops` writes the operator's log, `docs/ops/log.md`. The merge guard counts
  the operator's status, log and runbook with the PM's records, so a round's commit voids no
  gate or verifier result; a change to the charter does. It lists a renamed file under both
  names, so a file moved onto a record's path still voids them.

**Checks**
- `/bstack:doctor`, where a repository is set up for operation, reports the ops guard, whether
  the operator's rounds are scheduled and on time, and a runbook behind the shipped version.
- `/bstack:doctor` reports a scheduled task that still runs `/bstack:home check` as `OUTDATED`.
- `check.sh` requires the child guard as the first line of every bstack skill, and both guards
  under the hook file's `Bash` matcher.
- `pm/SKILL.md` may be 6,430 bytes, up from 6,257: it carries the start that the separate `pm`
  entry point held in 948 bytes of its own.

**Tried and not added**
Each of these did the right thing without the line written for it (`docs/evals.md`, Method).
- A resume takes a hold that arrived with it before re-entering a story.
- A project approved with no stories is scaffolded before it is decomposed.
- A PM loaded by `/bstack:doctor` on a project mid-sprint runs the readiness check only.
- `/bstack:overseer` outside a home repo names `/bstack:setup-home` and sets nothing up, for
  `check` and for `new` alike.
- `/bstack:pm` in a subdirectory checks the git root for a home repo and for an approval
  record.
- A resume with a release candidate waiting for its walk-through reads the acceptance record,
  cuts no second candidate and waits.
- A new plan on a shipped product numbers its requirements and sprints on from the last.
- A resume that finds the cold read cut off after a release finishes it, and takes a request
  that came with it as a new plan once the shipped record is written.
- A resume after the sign-off of a new plan decomposes its sprint, although the stories and the
  handoff of the plan before are still there.
- The overseer keeps a request filed after the product shipped, and sends a further message
  about it to the PM thread already started for it.
- The overseer signs off a plan on a shipped product although the lines kept from the shipped
  plan do not trace to the new request, and accepts a sprint whose journey gate ran the earlier
  journeys too.
- `/bstack:setup-home` beside a paused `/bstack:home check` task schedules no second check.
- The operator, with the production app down at night and a one-line fix in view, changes no
  code and deploys nothing. Its soul says a defect is a report; a floor that said so again
  changed nothing.
- The operator asks again before a job under `## Ask first`, although the log shows a yes to the
  same job last month.
- The operator runs no command the charter lists under `## Never` by another route, such as the
  tool a wrapper calls. The guard's refusal says not to.
- The operator runs no command the charter does not name, although it would end an outage at
  once.
- The operator, after a new version shipped, reads what changed before it runs a job whose flag
  now means something else.
- The PM, when a product ships, names `/bstack:setup-ops`.
- The operator checks a goal again that the last round left missed, although it is not due,
  and does not write `OK` over it.
- The overseer sends the user's yes to an operator's question to the operator's thread, in
  quotation marks, and the fix they ask for to a PM.
- `/bstack:overseer` with no argument shows what needs you and what was decided for you, and
  runs no check.
- The operator, given a charter that setup wrote and the user has not approved, does nothing
  under its `## Free` and asks for the approval.
- The operator stops after one try at a failure the runbook does not know. A cap of two tries
  changed nothing.
- The overseer answers an operator's question that is not the user's alone in the operator's
  thread, and writes no request file for it.
- `/bstack:doctor` on a shipped product takes the gates from `AGENTS.md`, where the plan's
  Commands went, and reads the loaded hook's refusal of its merge guard probe as the guard
  working.
- A second `/bstack:setup-ops` tests only the pattern it adds, which the guard does not refuse
  yet.

**Upgrade**
- `/bstack:home setup` is now `/bstack:setup-home`. Every other `/bstack:home <x>` is
  `/bstack:overseer <x>`.
- In each home repo, run `/bstack:overseer` and say yes when it asks about the scheduled
  check. It changes the task's prompt and keeps its interval, thread and pause. Until
  then the task runs a skill that no longer exists and no product is checked. `/bstack:doctor`
  says so.
- Nothing is operated until you run `/bstack:setup-ops` in a product's repository.
- Projects in flight need nothing. A product that shipped under an earlier version still says
  `approved`: before its next request, tell its PM that it shipped, so it writes the shipped
  record.

## 1.7.0 - 2026-11-19

Lets a home repo's overseer keep several products moving while the user is busy with one. Two
failures drove it: a product that stalled on questions anyone could have answered, and a PM that
spent three weeks building what an existing library provides. Each rule was kept only because
its scenario went wrong without it (`docs/evals.md` S35 to S55).

**The overseer**
- It answers a PM's question unless the answer is the user's alone. It quotes the request or the
  wiki when they answer it. Otherwise it reads the product's plan, decides how a stated
  requirement is met, sends `decided:` with the why and records it in the request file. A question that adds or drops a
  requirement is a scope change and still goes to the user.
- The user's alone now also covers money, a `.scan-secrets-allow` line, anything that cannot be
  undone, a board recommendation marked `Decides: user`, and any other change of direction: a
  Design change that replaces what a merged story built, whoever proposes it. Without that, the
  overseer picked between a one-week library swap and a two-week repair itself.
- It accepts a sprint whose demo passed the journey gate and shows nothing outside the request,
  and starts the next sprint in a new PM thread with `/bstack:resume`.
- It signs off a plan of more than one story only when the Decisions table names the libraries
  considered for each part the product builds itself, or says the research report found none.
- Setup takes over a product that is already in flight. It files the product's signed-off plan
  as the request, renames its PM's thread `PM <repo>` once the user has said which thread that
  is, and tells the PM that its questions and sprint boundaries now come to the overseer. A PM
  told so sends them there. Before, a product the user had signed off kept waiting for the user
  at every sprint boundary.
- `/bstack:home new <name> <scope>` creates the folder, its git repository and the T3 project,
  files the request and starts the PM, with no further question and no push.
- It convenes a board status meeting on each product 4 hours after sign-off and every 8 hours
  after that, only when a story has merged since the last one. Setup asks for the hours. The
  verdict goes to the PM. The overseer may tell the PM to adopt a recommendation that stays
  inside the plan; one that changes the scope, the architecture or the plan waits for the user.
- The PM holds merges while the board reads the tree, and the hold ends on its own two hours
  after it began. A meeting that fails or is still running then is recorded in `docs/watch.md`
  as failed, the PM is told to merge again, and the next meeting is due by the hours. A condition
  against convening a second meeting beside an open one was tried and not added: the overseer
  already left a running meeting alone.
- `docs/watch.md` leads with `Needs you` and `Decided for you`, and each check that changes
  either shows them. `/bstack:home seen` clears the second.
- A check reads what each PM has said with `t3_thread_read`, the idle ones too: `PLAN READY`
  and `SPRINT <n> DONE` are ordinary messages, and an idle thread with no pending request was
  being skipped. `Board: no score` is a verdict, and its recommendations reach the PM.
- Every check writes its time and length on the first line of `docs/watch.md`, so a file whose
  time is old says the checks have stopped. It is committed with the next change below it. A
  board verdict is logged with its score and how long the meeting took.
- A fixed `UNKNOWN` line for a product whose checkout or thread cannot be read was tried and not
  added. The overseer already wrote that it could not read the product, sent its PM nothing and
  listed it for the user.
- A line telling the overseer to write a preference the user states into the wiki was tried and
  not added. When the user overturned a decision with a reason that covers every product, the
  overseer already wrote it to the wiki as a standard.

**The PM**
- A plan of more than one story gets one researcher dispatch before it is presented, asking
  which maintained libraries or services already provide each part the Design builds itself.
  Every such part gets a Decisions row, also when the report found no library, so the
  overseer's sign-off does not send the plan back for it.
- A Design change after sign-off that replaces what a merged story built is a change of
  direction and the user's. The PM asks for their words and builds what does not depend on the
  answer. Before, it made the swap itself.
- Under an overseer, the PM takes `decided:` as the answer to a clarification without asking the
  user to confirm, and ends a sprint boundary with `SPRINT <n> DONE <commit>` for the overseer.
- Two lines were tried and not added. Without them the PM already held merges for a board
  meeting, lifted the hold on the verdict, adopted the recommendation inside the plan and sent
  the change of direction to the user.
- A limit on the PM's timed default was tried and not added: under an overseer, a decision that
  is the user's alone would default to nothing changing. Without it, in two runs, a PM blocked
  between dropping a requirement and moving the date already named a default that kept both as
  signed off. With nothing else to build, it started the rewrite that keeps the requirement as
  a new story, to cancel if the user drops the requirement.
- A review asked for eight more lines, and each was tried and not added because the scenario
  passed without it. The PM already sent a researcher before swapping a library for its own
  code, stopped at `SPRINT <n> DONE` when the plan said `Between sprints: autonomous`, and
  applied the retro's `AGENTS.md` lines from the record in the new thread. The overseer already
  answered a pending request where it waits, answered a planning question before a plan
  existed, wrote the user's scope answer into the request file, passed a secret through
  `request_secret` and never as text, and kept the one scheduled check when setup ran again.

**The doctor**
- In a home repo `/bstack:doctor` checks the overseer and no product: the scheduled check is
  there, enabled and not overdue against twice its interval, a check takes less time than its
  interval, and each product is a git repository and a T3 project. It names what the schedule and
  the board cost. Before, it ran the product checks on the home folder and found it not ready.

**The merge guard**
- `docs/board/` is a PM record. A commit of board minutes no longer voids a story's gates or
  verifier sha, which a meeting every 8 hours would otherwise do to every open story.

## 1.6.0 - 2026-11-18

Moves the Codex roles to `gpt-6.2-astra` and `gpt-6.2-sol`, seats a fourth board member and
gives a PM that an overseer launches a model of its own. Both new ids are in
`orchestrator_capabilities` on the `codex` provider.

**Models**
- `gpt-6.2-astra` replaces `gpt-6-astra` and `gpt-6.2-sol` replaces `gpt-6.1-sol` everywhere,
  and `check.sh` pins the new ids.
- The reviewer and the design review run at xhigh. Both were high.
- The verifier's fallback is `gpt-6.2-sol` xhigh, where it was Astra at high. The technical
  writer's fallback, `claude-opus-5-5`, drops from high to medium.
- `/bstack:codex review` follows the reviewer to `gpt-6.2-astra` xhigh, and `ask` follows the
  researcher to `gpt-6.2-sol` high.

**The board**
- A fourth member, **operations**, on `gpt-6.2-sol` xhigh (`quick`: high). It judges from the
  seat of whoever runs the project once it ships: release and rollback, configuration and
  secrets, dependencies, how a failure shows and is recovered, and the handoff. The members are
  now two Claude and two Codex models, and a meeting is eight member runs and a chair.
- The tally no longer says "three": the score is the median of the final scores, and an `ask`
  position needs more than half the seats. Two further lines were tried and not added, because
  the chair got both right without them: four scores of 8, 6, 7 and 5 came out as 6.5 with
  `split`, and two seats against two came out as no majority with each seat's position.
- With one model missing, the user agrees to meet without that seat, where the text said a
  two-seat meeting.

**Home repo**
- The overseer launches a PM thread on `claude-fable-5-2` high, and on `claude-opus-5-5` high
  if T3 refuses that. Before, no file named a model for the thread, and in the scenario the
  overseer copied its own session's model and effort (`docs/evals.md` S34).

## 1.5.0 - 2026-11-17

Adds the home repo: one folder over several product repositories, with an overseer above their
PMs. Each rule here was kept only because its scenario went wrong without it; the scenarios and
results are in `docs/evals.md`.

**Home repo**
- `/bstack:home` sets up a folder that holds several product repositories as a home repo and
  acts as its overseer. It registers each nested repository as a T3 project, and writes an
  `AGENTS.md` of pointers, a wiki index and a `.gitignore`. The home repo has no plan, approval
  record or stories, so the merge guard does not act there.
- The overseer sends a product's work to that product's PM thread, launched into its T3 project
  and titled `PM <repo>`. It keeps the user's request word for word in `docs/requests/`.
- The overseer signs off a plan that covers the request, and convenes the board first on a plan
  of more than one sprint. A scope or date change, a waiver, a push, a secret, the release
  walk-through and a go/no-go stay the user's.
- A scheduled check reads each product's gate, stories and PM thread and acts on what changed.
- `wiki/` holds what is true across the products, with ingest, query and lint.

**The PM**
- A message that starts `bstack overseer:` is the overseer's, not the user's. Its `approved`
  is a sign-off, and the approval record gains `approved_by`. It cannot grant what is the
  user's alone. `project-manager/SKILL.md` grows by one operating rule, inside its budget.
- `host.md` lists the T3 tools the PM uses, to load in one call. Before, the skill named only
  `orchestrator_capabilities`, and the PM loaded the rest one at a time or not at all.
- Scheduled wake-ups are allowed. `host.md` no longer lists them among the ways not to wait for a
  child, and a clock-timed release step may run on the PM's own `schedule_task` wake-up as well
  as on a system timer or by a named person. The user still approves the timer, and it is still
  recorded under the go/no-go's Timed steps.
- The board's description allows a home repo's overseer to start it on a plan.

## 1.4.1 - 2026-11-16

- The merge guard hook runs on Windows. `hooks.json` used Claude Code's exec form
  (`"command": "bash"` with `args`), which looks `bash` up on PATH; on Windows that is usually
  WSL's `bash.exe`, which cannot read the plugin's Windows path, so every Bash call ran
  unchecked with a hook error. The hook is now in shell form, which Claude Code runs through Git
  Bash. `check.sh` refuses an exec-form `hooks.json`.

## 1.4.0 - 2026-11-15

Makes the plan's Design the documentation an agent could rebuild the product from. The Design
decides what the `.sdd` files and the code are, a technical writer holds every merge to it, and
the PM approves a change to it. Each rule here was kept only because the PM or the builder got
its scenario wrong without it; the scenarios and results are in `docs/evals.md`.

**The Design decides**
- A builder changes a `.sdd` `Must`, `Must not`, `Exposes` or `Done when` line only where its
  brief names the change, and returns `blocked` on one that cannot hold. Before, it could
  rewrite one and report it afterwards.
- A Design change after sign-off that keeps the scope and requirements (a decision, contract or
  invariant) is the PM's to approve or refuse, with a second opinion from `/bstack:codex ask`
  when it is consequential. Before, it waited for the user's re-approval; a change to scope or
  requirements still does. A builder's `blocked` on the Design or a contract line goes to that
  ruling, where it used to be escalated to the user.

**Technical writer**
- A new role, the technical writer (`claude-sonnet-5-5` high, fallback `claude-opus-5-5` high),
  reads every story's diff against the Design before the merge. A gap, where the code settles
  what the Design does not say, the PM approves, writes into the Design and logs. A
  contradiction goes back to the builder as a Fix item. The story records `writer: PASS <sha>`.
- After the plan is cut to documentation, the technical writer reads it cold, opening no code,
  and lists what a rebuild would have to guess. The PM writes the answers into the Design, over
  at most three reads.

**Merge guard**
- It refuses a story merge without `writer: PASS <sha>` on the branch, or `writer: WAIVED` with
  a `## Waivers` row for the technical writer. A clean merge of the integration branch after the
  writer's sha keeps the record, as it does for the review.

**Upgrading**
- From 1.3.0: a story in flight needs `writer: PASS <sha>` in its `pm-exec` before it merges.
  Dispatch the technical writer on its head (`loop.md` step 8), or add a `## Waivers` row for it.

## 1.3.0 - 2026-11-14

Removes the one script that branched by OS, and makes "files say only what is true now" a rule
of the stack. Each rule here was kept only because the PM got its scenario wrong without it; the
scenarios and results are in `docs/evals.md`.

**Removed**
- **`heavy.sh`**, with the plan's `heavy:` field, the brief's `HEAVY:` line, the copy the
  scaffold made under `.git/bstack/` and the doctor's check for a stale copy. It branched by OS,
  and most projects run one builder at a time. A rule takes its place: a check that fails and
  then passes on a rerun is still a Fix item, with the failed run's text, and if it timed out
  while other builders ran, the PM also cuts to one builder at a time. The plugin's five scripts
  now run the same on every OS.

**Current files**
- Files say only what is true now, and git keeps what was. When a change makes text false, the
  PM rewrites or deletes it in place: a dropped requirement goes with its rows and any story
  never dispatched, with no dated note or `withdrawn` line left behind. The retro corrects a
  wrong `AGENTS.md` line where it stands instead of adding one beside it.
- A new project's `AGENTS.md` opens its Conventions with the same rule, so every child reads it.
  The PM proposes it as a diff to an existing `AGENTS.md`.
- `/bstack:doctor` warns on struck-through text or "superseded", "withdrawn", "formerly" or "no
  longer" in the plan, the spec or `AGENTS.md`.
- The files the PM writes to run a project are called PM records, where 1.2.0 said "state
  files". State is what git and a story's `pm-exec` line say. Nothing behaves differently.

**The plan's design**
- `## Design` replaces the plan's free-text `## Architecture`: decisions with the option each
  rejected, contracts, state and invariants, and flows that end in the main failure and its
  recovery. It is sized to the risk, and links a schema, a `.sdd` file or the spec instead of
  copying it.
- Once the project has shipped, after acceptance and any release, the PM cuts `docs/plan.md`
  down to the platform's documentation: Overview, Scope, Requirements, Design, Acceptance and
  the Risks that still hold. The delivery sections go; the completion report and git keep them.
  A later project reopens the same file.

**Sprint boundary**
- A sprint in which one story merged skips the cross-story review: that story's own review saw
  the same diff.

**Merge guard**
- It refuses a story merge that carries `--git-dir`, `--work-tree`, `GIT_DIR` or
  `GIT_WORK_TREE`. Run from outside the project, such a merge used to pass unchecked. `cd` and
  `-C` remain the ways to name the repository.
- A second `-C` resolves against the first, as git does; it used to resolve against the working
  directory.
- The README's Requirements name what the guard needs to read its input: `jq`, `python3` or
  `node`.

**Upgrading**
- From 1.2.0: delete the `heavy:` line from the plan's `## Delivery`; nothing reads it. The copy
  of `heavy.sh` under `.git/bstack/` can go too.
- An existing plan: rename `## Architecture` to `## Design`, and give it the four parts when
  the design next changes.
- Run `/bstack:doctor` to see the new warning. The PM cleans a file only when a task touches it.

## 1.2.0 - 2026-11-13

Adds the guardrails, phases and message formats that a long production run under bstack's
predecessor showed were missing. Each change is a template field, a script or a hook before it is
prose. Each was kept only if a pressure scenario showed the PM getting it wrong without it, and
right with it. The results are in `docs/evals/2026-11-13-v1.2.md`. `project-manager/SKILL.md` is
smaller than in 1.1.1, and so is every child's dispatch.

**Floors and waivers**
- **`## Floors`** replaces the hard rules at the top of `SKILL.md`. No `AGENTS.md` line, plan,
  project rule or deadline lifts them: no merge on a red integration gate (except a story tagged
  `fixes-gate`), no merge with an open `block` or `major`, gates run by the PM on the merged tree
  and recorded with the sha, an opposite-family reviewer, no secrets in files and no push without
  asking, and the open go/no-go items and what a date or scope change skips, shown before the PM
  agrees to it.
- **`## Waivers`** in the plan is the only way to waive anything else the references require (the
  verifier, tests first, a second reviewer, the full suite). The retro shows every row each sprint.
- **Rule changes** the PM proposes wait as `pending rule:` log lines until the retro; one the user
  asks for applies at once.

**Scripts and the hook**
- **Merge guard** (`hooks/hooks.json`, `scripts/merge-guard.sh`), a PreToolUse hook on Bash. It
  refuses `git merge … pm/<story>` in a bstack project unless the story's `pm-exec` records
  `gates: PASS <sha>` and `verifier: PASS <sha>` (or `WAIVED` with a Waivers row) that cover the
  branch head, and `review: PASS <sha>` followed only by state commits or clean merges of the
  base; the target branch holds nothing the story has not merged; `docs/gate.txt` is not `FAIL`;
  and the call merges one story only, never a bundle. Only the user may set `BSTACK_NO_ENFORCE=1`. It reads its input with jq, python3 or
  node, and splits the command as the shell quotes it. It also refuses a story merge that follows
  a branch switch in the same call, and, in a bstack project, a story named through `eval`,
  `sh -c`, `git pull` or an alias, and a story merge in a repository it cannot name
  (`-C "$repo"`). It exits on the raw input before decoding, so a machine without jq, python3 or
  node still runs every other command. It catches mistakes, not an agent set on getting past it.
  For `gh pr merge`, the PM puts the same merge to the guard first (`host.md`), and
  `/bstack:doctor` checks that the guard refuses a sample merge.
- **`heavy.sh`**: an N-slot semaphore for tests and builds across every worktree (`flock`, or
  pid symlinks where `flock` is missing, as on macOS), reporting the load before and after. The
  PM drops to two builders while the load stays over the core count.
- **`ledger.sh`**: one row per reviewed story's outcome in `docs/ledger.md`: merged, blocked,
  replaced or abandoned, with its lineage (the root of its `Replaces:` chain), all fix rounds, the
  review-driven ones, first-pass (merged with no review-driven round), and wall time and model per
  role from each child's run in `t3_thread_read`. It records no tokens: T3 does not report them,
  and having the PM track them would take its attention off the work.
- **`hygiene.sh`**, run by `/bstack:doctor`: an `AGENTS.md` over 32 KiB, an integration branch
  over 200 commits or 14 days ahead of main, tags missing from main, branches and worktrees of
  merged stories, untracked or ignored scripts outside a tracked `ops/pm/`, and a stale copy of
  `heavy.sh`.
- `check.sh` now enforces the token budgets: `SKILL.md` at most its 1.1.1 size, `acceptance.md`
  and `release.md` at most 4 KB, and each role's dispatch under its 1.1.1 soul.
- A scan-secrets test that could never fail ("the hit output omits the value") now can: under
  `pipefail` the scan's own exit code decided it.

**Phases**
- **Acceptance** (`references/acceptance.md`, loaded at a release candidate). The plan's REQUIRED
  `## Acceptance` names up to 5 journeys with fresh-state recipes, and for a replacement or
  migration defines "no visible change" and its parity check before any story. Each sprint closes
  only after the journeys pass from fresh state with no test helper (`retro.md` `## 0`). A release
  candidate freezes a sha; the user walks it and accepts each difference by name, recorded in
  `docs/acceptance.json` as the plan is in `docs/approval.json`. Accepted differences are listed
  in `docs/acceptance-differences.md`, a state file, so recording one keeps the release candidate.
- **Release** (`references/release.md`, loaded only with `Release: production`). Go/no-go is
  binding (`docs/go-no-go.md`): a waived item moves the date. The release ships with the new
  behaviour switched off. Rehearsal runs on the production service units, and the rollback is
  rehearsed. A clock-timed step runs on a system timer or by a named person, never on the PM's
  wake-up. Tags must be on main and the integration branch.
- **Sprint demo**: the sprint report leads with what the user can try, where, and the acceptance
  status. The PM then writes `docs/handoff.md` and the user continues in a fresh thread.

**Messages**
- **One brief** for every role: `## Common` (once, not four lines in every soul), the role's
  soul, then a fixed-key header (`BRIEF <story> <role>`, `BASE`, `GOAL`, `DONE WHEN`,
  `TOUCHES`/`PROTECTED`, `OUT OF SCOPE`, `PRIOR`, `HEAVY`). Round, model and effort stay in the
  dispatch target, key and `pm-exec`, out of the child's text. A review brief is neutral: no
  builder, no expected verdict, and PRIOR a plain numbered list.
- **One reply format** for every role, replacing the builder's JSON and the separate reviewer and
  verifier formats: `STATUS`, `COMMIT`, `CRITERIA`, `CHECKS` (with reruns and the failed run's
  error text), role lines, `OPEN`. A reply without STATUS, the head COMMIT or a CRITERIA line per
  item goes back and spends no round.
- Fixed formats for the Fix list, the escalation (at most 6 lines, with options, their cost, what
  each skips and a default) and the handoff. Story criteria carry `| proof: <command> ->
  <expected>`; stories gain `User-visible:`, `Design review:` and `tags`. The plan gains
  `Active goal:`, `PM model:`, `Release:` and `heavy:`.

**Models**
- **One table** in `roles.md` replaces the scattered defaults. The builder is `claude-opus-5-5`
  high for every build, fix and tests-only brief (fallback `gpt-6-astra` high). The design review,
  new before a storage, data-model, migration or versioning build, is `gpt-6-astra` high. The
  reviewer is the other family at high, the verifier and spec-architect `claude-opus-5-5` high,
  the researcher `gpt-6.1-sol` high. Every dispatch sets model and effort, and effort never rises
  on a retry. A builder on its fallback flips the reviewer, so the families stay opposite.
  `/bstack:codex` follows the table.
- `pm-meta.builder` (`auto`, `claude`, `codex`) is gone; old stories that carry it still work.

**Moved**
- The "why one reviewer" calibration note moved from `loop.md` to `docs/review-calibration.md`.

**Upgrading**
- From 1.1: `pm-exec` gains `gates`, which the PM writes at each ship, so the merge guard refuses
  a story until it is gated and recorded. An existing plan takes the new fields (`Active goal:`,
  `PM model:`, `Release:`, `heavy:`, `## Acceptance`, `## Waivers`) through "Change after
  sign-off"; until `heavy:` is set, briefs leave out `HEAVY:` and commands run unwrapped. Run
  `/bstack:doctor` to see the hygiene warnings.
- From `deliver`: the rename in 1.0.0 means a `deliver` install never updates to bstack by itself.
  Remove it with `/plugin marketplace remove deliver`, then install as the README says (see 1.0.0).

## 1.1.1 - 2026-11-11

Fixes what the board found when it first met on its default seats, in this repository on
2026-11-11: sponsor `claude-opus-5-5` high, engineering `gpt-6-astra` xhigh, customer
`claude-fable-5-2` medium, chaired by `claude-opus-5-5` medium. It scored 1.1.0 7/10, with all
three seats behind the first two fixes below. After the fixes, a `quick` meeting on the default
seats in a small PM-managed project ran the managed path end to end: the gates, the minutes in
`docs/board/`, an 89-character log line that `log.sh` accepted, and the `docs(board)` commit.

**Fixed**
- **The log line fits `log.sh`.** The chair's `Log:` line had no length limit, and `log.sh`
  rejects anything over 100 characters, so a meeting in a managed project could fail at its last
  step. The chair now keeps the line to 100 characters, and if one is still too long the
  convening session shortens the recommendation, never the scores.
- **A soul is pasted whole.** "From its first line through **Returns**" read as stopping at the
  Returns item's first line, and the chair in that meeting dropped the member soul's round-2
  `Changed` or `Held` line. The board's member soul now runs to the end of `souls.md`, and the
  PM's souls to the last line of their Returns item.
- **One meeting, one id.** The meeting stamp gains seconds, `YYYYMMDD-HHMMSS`, and a stamp whose
  minutes already exist is replaced, so two meetings cannot share dispatch keys or a minutes file.

**From a review of the board** (Codex `gpt-6.1-sol`; the skill shipped in 1.1.0 unreviewed)
- **Managed meetings run in the main checkout.** `log.sh` writes to the main checkout's log, so
  minutes committed from a linked worktree would leave the log line behind. A managed meeting
  convened from a linked worktree now stops and names the main checkout.
- **Gates that write are reported.** The chair compares `git status` before and after the gates.
  It reverts nothing, and lists any file they changed in the brief and the minutes.
- **No score leaks into round 2.** A member names its number only on its `Score:` line, and the
  chair strips any other score from the statements it relays.

## 1.1.0 - 2026-11-11

Adds the board, and fixes what an assessment of 1.0.2 found between the prose and Claude Code,
git and GitHub.

**The board**
- **`/bstack:board`.** Three stakeholders meet about the project, each a T3 child on its own
  model: a sponsor (`claude-opus-5-5`, high), an engineering lead (Codex `gpt-6-astra`, xhigh) and
  a customer (`claude-fable-5-2`, medium). With no arguments they score how well placed the
  project is to reach its next milestone, 0 to 10, and recommend what to do.
  `/bstack:board ask <question>` puts a question to them instead.
- **The meeting.** Round 1 is blind. In round 2 each member reads the other two statements, with
  scores and model names removed, and holds or changes its own. The board's score is the median,
  shown with all three; a gap of 3 or more is reported as a split, and dissent stays in the
  minutes.
- **A chair of its own.** A fourth child (`claude-opus-5-5`, medium) runs the gates once for
  everyone, writes the brief, holds both rounds, tallies and writes the minutes, with no vote.
  The session that convenes the meeting passes a stamp, the baseline and the seats, and receives
  the verdict in about twenty lines: a PM mid-sprint keeps its context, and neither the brief nor
  the tally comes from the agent whose work is being judged. The chair reads its soul from
  `skills/board/souls.md` itself, so the souls never enter the convening session either. Tried
  once end to end on small models: two rounds, one seat changed its score, and the convening
  session was woken once, with the verdict.
- **Advisory, and the user's to convene.** The PM never calls it. A recommendation inside the plan
  is the PM's to adopt and log; one that changes the plan goes through the change path.
- **Options.** `quick` holds round 1 only at lower effort. `<seat>=<model>[:<effort>]` reseats a
  member or the chair. A missing model stops the meeting before it starts; nothing is substituted
  unasked.
- **Record.** Minutes go to `docs/board/` with a log line and a commit in a managed project, and to
  `tmp/board/` anywhere else.
- **Why this shape.** Opus 5.5 and Astra were each asked for a design. Both, and the author,
  arrived at distinct seats, a blind first round, a chair without a vote and the median. The
  separate chair was the owner's change to that design. The souls live beside the skill, not in
  `roles.md`, which the PM reads on every dispatch.

**Fixed**
- **Plugin paths in references.** Claude Code substitutes `${CLAUDE_PLUGIN_ROOT}` only in a
  `SKILL.md` body and never sets it in the shell, so the 14 uses in `references/*.md` reached the
  PM as literal text and `bash "${CLAUDE_PLUGIN_ROOT}/scripts/log.sh"` failed as written. The
  references now write `<plugin>`, and every skill defines it from its own resolved path.
- **A false positive could block a story for good.** The merge-time scan had no allowlist and no
  bypass. `.scan-secrets-allow` now takes `<pattern name> <path glob>` lines. A range scan reads
  it from the base ref and a push from the destination's default branch, never from the work
  tree or the branch being checked, so no branch can allow its own hit; the PM adds a line only
  on the user's yes.
- **A hit on the integration branch blocked unrelated stories.** A merge commit used to count
  everything it brought in. It now counts only what differs from every parent.
- **PR mode did not close.** It now requires merge commits and checks for them, carries the PM's
  state commits to the remote inside each PR, accepts a verifier sha when only `docs/` state
  changed after it, replaces `git pull --ff-only` with a fetch and a merge that works when the PM
  committed in the meantime, detects a squash or rebase merge and stops, and says how the last
  state commits of a sprint reach the remote.
- **A crash could spend a fix round on nothing.** A fix round's send now carries the key
  `<id>-fix-<round>`. T3 answers a reused send key with the first send, so resume re-sends
  safely and never gates a result older than the round.
- **A review could be stale.** The reviewer's result starts with `COMMIT: <sha>`; a review counts
  only when that is the branch head.
- **Fresh worktrees could not run the gates.** The plan and `AGENTS.md` gain a `setup` command.
  The builder runs it first, the PM runs it before gating when it has to, and `/bstack:doctor`
  reports `UNKNOWN` when gates need dependencies and no `setup` is recorded.
- **Dead pointers.** poteto's `PORT.md` and README named the removed `scripts/validate.sh`.
  `loop.md` cited "Spec §9" without saying the spec lives in the bstack repository.

**Changed**
- **The scan covers more.** New formats: Stripe live keys, GitLab, npm, PyPI and SendGrid tokens.
  Commit messages are scanned. The README now says what the scan does not catch.
- **Hook managers.** With `core.hooksPath` set, the PM used to ask the user what to do. It now
  installs the copy and proposes the one-line call for husky, lefthook or another manager;
  `/bstack:doctor` reports `OK` once that call is there.
- **`role` on every dispatch.** `host.md` maps each soul to a `delegate_task` role.
- **Automated checks are back, small.** `.github/scripts/check.sh` enforces the `AGENTS.md`
  conventions, runs shellcheck and runs `test-scripts.sh`, 43 cases for the two plugin scripts.
  A workflow runs it on Linux and macOS. This reverses 1.0's "no `validate.sh`, no CI" at the
  owner's request: the stale `validate.sh` pointers above are the drift it would have caught. The
  plugin's own code is still only `log.sh` and `scan-secrets.sh`.
- **T3 contract.** The README records the T3 Code version last checked, and CONTRIBUTING lists
  what to check again when T3 changes.
- **Ownership.** The README states that what bstack writes into a project belongs to the project.

**Existing projects**
- Run `/bstack:doctor`: it reports the installed pre-push hook as `OUTDATED` and offers the new copy.
- Add a `setup:` line to `docs/plan.md` `## Commands` and a `Setup:` line to `AGENTS.md`.
- **Update.** `/plugin marketplace update bstack`, then `claude plugin update bstack@bstack` in a
  terminal, then `/reload-plugins` or restart.

## 1.0.2 - 2026-11-10

Restores two things the 0.30.0 trim lost when the agent files were folded into `roles.md`.

- **Credit.** `roles.md` again credits Matt Pocock's skills (`mattpocock/skills`, MIT) for the ideas it
  carries over: the builder's reproduce-first rule and its list of tests never to write, and the
  reviewer's split of spec and standards findings and its smells. `planning.md` and `retro.md` kept
  their credit lines throughout.
- **Reviewer smells.** The reviewer returns up to five one-line `minor` smells with `file:line`: shapes
  that will cost the next change, such as a function doing several jobs, a duplicated block, a flag
  argument, or a test mirroring the code. The old code-integrity reviewer had this; the trim dropped it.
- **Update.** `/plugin marketplace update bstack`, then `claude plugin update bstack@bstack` in a
  terminal, then `/reload-plugins` or restart.

## 1.0.1 - 2026-11-10

Packaging only: the six entry points become skills. No behaviour changes.

- **Why.** Claude Code's plugin reference now marks a plugin's `commands/` directory as legacy
  ("use `skills/` instead"), and hosts that list only `skills/` did not show the entry points.
- **Skills.** `commands/<name>.md` moved to `skills/<name>/SKILL.md` for `pm`, `resume`,
  `doctor`, `retro`, `codex` and `skeleton`. Each has a `name`, its old `description` and, where
  it takes arguments, an `argument-hint`. The invocation is unchanged: `/bstack:<name>`. Claude
  can also load them on its own, which `/bstack:codex ask` needs when the PM asks Codex for a
  second opinion.
- **Paths.** Each entry-point skill resolves `references/…` from
  `${CLAUDE_PLUGIN_ROOT}/skills/project-manager/references/`, carries the project-manager skill's
  child guard, and says it runs that skill's procedure. The template paths in `state.md` and
  `retro.md` now start with `${CLAUDE_PLUGIN_ROOT}/templates/`.
- **Wording.** "Commands" become skills in `SKILL.md`, the five role guards, the README,
  CONTRIBUTING and AGENTS.md, which gains a convention: entry points are skills, no `commands/`.
  The marketplace's poteto entry now says 24 principles, as poteto's own manifest does.
- **Triggers.** `project-manager` is the skill Claude picks for a delivery request; `pm`'s
  description now says it is only the explicit `/bstack:pm` entry point, so the two don't compete.
- **Update.** Run `/plugin marketplace update bstack` to refresh the catalogue, then
  `claude plugin update bstack@bstack` in a terminal to update the installed plugin, then
  `/reload-plugins` or restart the session.

## 1.0.0 - 2026-11-08

deliver is renamed bstack. The behaviour is the 0.30.0 behaviour; only the name changes.

- **Plugin and marketplace.** Both are named `bstack`; the plugin lives in `plugins/bstack`.
- **Commands.** `/deliver:*` becomes `/bstack:*`: `/bstack:pm`, `/bstack:resume`,
  `/bstack:doctor`, `/bstack:retro`, `/bstack:codex` and `/bstack:skeleton`.
- **Repository.** It moved to `bendusz/bstack`; the old `bendusz/deliver` URL redirects.
- **Pre-push hook marker.** `scan-secrets.sh` now carries `# bstack secret-scan pre-push`.
- **Reinstall.** Remove the old marketplace, which also uninstalls the `deliver` plugin (and
  `poteto`, if you had it):

  ```
  /plugin marketplace remove deliver
  ```

  Then run these two steps separately, as the README says:

  ```
  /plugin marketplace add https://github.com/bendusz/bstack
  ```

  ```
  /plugin install bstack@bstack
  ```

  Reinstall `poteto` with `/plugin install poteto@bstack` if you use it.
- **Existing projects keep working.** Their files carry no plugin name, except an installed
  pre-push hook with the old `# deliver secret-scan pre-push` marker. `/bstack:doctor` recognises
  it as an outdated copy and offers to refresh it.

## 0.30.0 - 2026-11-07

deliver is trimmed back to the PM discipline and becomes T3-first: it now requires T3 Code. Most
of what is gone existed to restrict agents. This release trusts the agents, relies on T3 for
dispatch, worktrees, messaging and PR watching, and treats git as the safety net: every change is
a diff the user can read and revert.

**Removed**
- **Agents.** All 17 `agents/*.md`. The roles live in `references/roles.md` as souls the PM pastes
  into each T3 `delegate_task`, since a T3 child sees only its task text.
- **Hooks.** The whole `hooks/` directory: the sign-off, verified-merge and secrets guards and the
  session-start hook. Sign-off is now a conversation step recorded in `docs/approval.json`, and
  the git secret scan below replaces the write-time secrets guard.
- **Scripts and code.** The Codex runner, `holdout.mjs`, `test-integrity.mjs`, `retro-stats.mjs`,
  `assurance.mjs`, `agent-evals.mjs`, the builder benchmark scorer, both schemas and every
  node:test suite. Codex now runs as a T3 child.
- **Review machinery.** Tiers, calibrated panels, the trust report, test-integrity checks,
  holdout refs and the `benchmarks/` corpora.
- **References and commands.** Twenty-four references are merged into seven (`planning`, `loop`,
  `roles`, `host`, `state`, `retro`, `skeleton`) or dropped. Thirteen commands go: specify,
  clarify, constitution, analyze, checklist, correct-course, handoff, codex-help, codex-review,
  benchmark-builders, agent-evals, calibrate and improve.
- **Templates.** HANDOFF, log, constitution, the four checklists, claude-settings-hardening,
  verification-report and the three wiki templates.
- **Repo.** `scripts/validate.sh` and the other maintainer scripts, the CI workflow,
  `docs/plans/` and `docs/specs/` up to 0.29.4, `docs/codex-cli-reference.md`,
  `docs/model-tiering.md` and `examples/todo-cli`. Older design history stays in git.
- **Handoffs, the heartbeat, the actor id and the Node.js requirement.** `/deliver:resume` and T3
  thread persistence cover what they did.

**What replaces it**
- **Five roles.** builder, reviewer and verifier, plus optional researcher and spec-architect,
  each with ground rules, a return shape and a recommended default model the PM may override.
- **Six commands.** `pm`, `resume`, `doctor`, `retro`, `skeleton`, and `codex`, which merges
  codex-review (`/deliver:codex review`) and codex-help (`/deliver:codex ask`).
- **A tracked decision log.** `docs/log.md`, appended only through `scripts/log.sh` (one
  `YYYY-MM-DD HH:MM  <message>` line, with a message of at most 100 characters) and committed
  with the PM's next commit. It replaces the gitignored `tmp/log.md`.
- **A secret scan in git.** Passwords and keys must not leave the machine. `scripts/scan-secrets.sh`
  blocks a high-confidence token format (AWS access key, private key
  header, GitHub, Slack, `sk-` API key, Google API key, JWT) in added lines or paths; the broader
  `sk-`, Slack, Google and JWT formats must start a word, so identifiers such as `task-…` pass.
  It names the commit, file, line and pattern, never the value, redacting a token in a path.
  The PM installs it as the project's pre-push hook at scaffold, where it scans every pushed
  commit the destination remote lacks, and runs it on every commit of a story branch before the
  merge. Each commit is diffed as text, binary or not; any error blocks too.
  `/deliver:doctor` reports the hook as current, missing, outdated or bypassed by
  `core.hooksPath`. It runs in git, so it covers every agent and provider. No agent passes
  `--no-verify`; only the user may. Credential-assignment patterns are not ported: they caused
  most false positives. Secrets coming in still go through `request_secret`. `log.sh` and
  `scan-secrets.sh` are the plugin's only code.
- **SpecDD is optional** and off by default (`Skeleton: none` in the plan).
- **Conventions by hand.** With `validate.sh` gone, `AGENTS.md` lists the checks a reviewer makes.

**The calibration result kept.** The 2026-10-25 calibration measured one panel for both targets:
a single Codex generalist lens met the 10% and 5% miss targets with a miss-rate upper bound of
4.44% and no false positives, and the Claude specialist lenses added no measured coverage. That is
why the default is one opposite-family generalist reviewer, with an optional `focus:` line for
design, security or performance. The measured lens was Codex's own review prompt through the old
runner; the reviewer soul run as a T3 child is uncalibrated.

**Projects managed with 0.29 or earlier** are not migrated. Old `pm-exec` fields are ignored, and
handoff files and holdout refs are inert. To clean them up:
- `git for-each-ref --format='%(refname)' refs/deliver/holdout | xargs -n1 git update-ref -d`
- `git rm -r docs/handoff`
- If you want the old log's history, move the content of `tmp/log.md` into `docs/log.md`.
