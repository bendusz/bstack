# Host: T3 Code

bstack runs only under T3 Code. Every child is a T3 thread you start, message and clean up.

## Probe
At session start, call `orchestrator_capabilities` once; it lists the providers, models and
options you may target. If it is missing or fails, say "bstack requires T3 Code" and stop.
Call it again only after a dispatch error or a provider change the user names.

## Tools
T3's tools load by name: one `ToolSearch select:` call, with the `mcp__t3-code__` prefix on each.
- Children: `orchestrator_capabilities`, `delegate_task`, `task_status` (a finished child's
  result), `task_cancel` (stop a child you no longer need)
- Threads: `t3_thread_send`, `t3_thread_read`, `t3_pending_request`; `t3_thread_list` and
  `t3_project_list` to check who sent a message (`planning.md` `## 4`)
- The user and the clock: `request_secret`, `schedule_task`; `## Notify` reaches a user who is
  away
- PR mode: `link_pull_request`, `watch_pull_request`, `unwatch_pull_request`

## Dispatch
- Every role goes through `delegate_task`: model and effort are explicit, and each child has a
  thread you can message. `task` is built as `roles.md` `## The brief` says; `title` is
  `<story-id> <role>`.
- `target` shapes, with the model and level from `roles.md` `## Models`, never left to inherit:
  - Claude: `{"providerInstanceId":"claudeAgent","model":"<id>","options":{"effort":"<level>"}}`
  - Codex: `{"providerInstanceId":"codex","model":"<id>","options":{"reasoningEffort":"<level>"}}`
  - Antigravity: `{"providerInstanceId":"antigravity","model":"<id>","options":{"thought_level":"<level>"}}`
  - Always set Codex `reasoningEffort`: T3's per-model default can be `low`.
- `role` is `implementation` for a builder, `test` for a tests-only builder, the verifier and a gate run,
  `review` for a reviewer, a technical writer or a board member, `research` for a researcher,
  `general` for the board's chair.
- `clientRequestId` is `<story-id>-<role>-<round>`, for example `S1-2-builder-0` or
  `S1-2-reviewer-1`. Reuse a key only to retry a dispatch whose response was lost: T3 returns
  the original child. It never restarts one; continue a cancelled child as `## Messaging` says.
- Builders use `isolation: "worktree"`. T3 starts the worktree from your HEAD commit, so commit
  the claim first. Reviewers, verifiers, gate runs and technical writers use `isolation: "shared"`; their
  brief names the recorded `pm-exec.worktree` path, and they run git and the gates there
  (`git -C <worktree>`).
- The `delegate_task` and `task_status` results carry neither the worktree path nor the branch.
  Only the builder reports them, in its BRANCH/WORKTREE line. Record `childThreadId` as `thread`,
  and its `branch` and `worktree`, in the story's `pm-exec` (`state.md`).
- A new worktree holds only what git tracks: no installed dependencies, no `.env`. The builder
  runs the plan's `setup` first (its soul says so), and a gate run runs it once if the gates
  still cannot start (`loop.md` step 4).
- The native Explore agent is for a quick read-only look, which is never yours to take (Rules,
  1), and never for a role. Children may
  start their own subagents inside their brief and report them; do not manage those.
- Wait without polling: the default `async` mode wakes you when a child completes. No `task_status`
  loops, sleeps or watchers. Follow the `next` a result gives.
- A T3 restart or a user Stop cancels running children; resume per `state.md` `## Resume`.

## Messaging
- A fix round goes to the same builder: `t3_thread_send` to the recorded `thread`, so it keeps its
  context; a send to a finished thread starts a new run. Send the triaged Fix list, never a
  reviewer's raw output, with `clientRequestId` `<story-id>-fix-<round>`. T3 answers a reused send
  key with the first send and starts no second run, so resending after a lost response is safe.
  To continue a cancelled or interrupted child, send to its `thread` too, naming its recorded
  branch and worktree and telling it to continue the story or Fix list.
- Children may message only thread ids their brief names, such as a researcher's thread. A builder
  never messages its reviewer or verifier, so never name those to it; findings flow through you.
- Read a child's question with `t3_pending_request`; answer it there (`action: "respond"`) when
  the answer is within the signed-off plan, else escalate to the user and log it.
- Every new review or re-check is a new `delegate_task`, never a send to an old reviewer thread.
- **An ask has an id.** A question you put to the overseer, the user or another agent after
  sign-off is one line:
  `ASK <id> | <the question> | <evidence: a sha or path:line, never a paste> | default: <what you do meanwhile>`
  `<id>` is `<story-id>/Q<n>`, or `plan/Q<n>` for one about no story, `n` the next number
  `docs/log.md` has not used. Log the ask with its id. The answer names the id; until one does,
  the ask is open whatever else has been said to you since, and your default stands. One ask
  and one answer: when the answer does not settle it, rule or escalate, never ask a third time.

## Notify
To reach the user when work stops on them:
`bash "<plugin>/scripts/notify.sh" "<one line: what stopped, and what you need>"`. It sends to
every channel in the user's own notify file, which sits outside every repository. Never read
that file: a channel's URL is a secret.
- Exit 3: no channel is set. Use the host's push notification, if it offers one.
- Exit 1: every channel failed. Say so in the thread.
- A user who gives you a webhook or a command to reach them by: add its line to that file. The
  header of `notify.sh` gives the path and the three kinds of line. A URL they did not paste
  comes through `request_secret` with `delivery: "file"`. Then run `notify.sh --check`.

## Worktrees
- T3 puts a builder's worktree at `~/.t3/worktrees/<project>/t3-<id>`, on a branch `t3/<slug>`
  from the task title. Once the builder switches to its `pm/…` branch, that one stays unused.
- T3 does not clean up. After a story merges, in this order:
  1. Before removal, find the `t3/<slug>` branch: `git worktree list --porcelain` while the worktree
     is on it, else `git -C <worktree> reflog` (`checkout: moving from t3/<slug> to pm/…`).
  2. Confirm it is clean: `git -C <worktree> status --porcelain` prints nothing. If not, stop and
     ask the user; never remove a dirty worktree.
  3. `git worktree remove <worktree>`, never `--force`.
  4. `git branch -d t3/<slug>`, the leftover T3 branch.
  5. `git branch -d pm/S<sprint>-<n>-<slug>`, the merged story branch.
- Never touch a worktree not recorded in a `pm-exec`; never remove or prune any other.
- Do not run the PM from a T3 worktree thread while the root checkout holds the integration
  branch: git refuses to check one branch out twice, so you could not merge. Say so, and ask the
  user to start the PM in the root workspace. To detect it:
  - You are in a worktree thread when the two lines of
    `git rev-parse --path-format=absolute --git-dir --git-common-dir` differ. `--path-format`
    needs git 2.31 or newer; on older git, say it is not detectable.
  - The root checkout holds it when the first entry of `git worktree list --porcelain` has
    `branch refs/heads/<integration branch>`, the `Integration branch:` in `docs/plan.md`.

## PR mode
Only when the user asks for real PRs, `gh auth status` succeeds and a GitHub remote exists. PR mode
needs merge commits: if `gh repo view --json mergeCommitAllowed` says `false`, say so and stay on
local merges, because your commits could never fast-forward onto a squashed or rebased history.
- **State rides in the PR.** Your claim, status and log commits live on the local integration
  branch and are never pushed on their own. `loop.md` step 8 merges that branch into the story
  branch, so each PR carries them, and a protected branch needs nothing more.
- **Open.** Push the story branch through the pre-push scan; a block is escalated to the user,
  never bypassed with `--no-verify`. An approved `.scan-secrets-allow` line counts for a push
  only once the remote's default branch holds it: ask the user to push that one commit, or to
  merge a PR that holds only that file, before the story branch goes up. Open the PR with the merge body `loop.md` gives, then
  `link_pull_request` and `watch_pull_request`. A wake is news, not a merge decision.
- **Merge.** The merge guard does not see `gh pr merge`, so put the same merge to it first, from
  the integration branch with the story branch at the PR head:
  `printf '{"cwd":"%s","tool_input":{"command":"git merge --no-ff %s"}}' "$PWD" <branch> | bash "<plugin>/scripts/merge-guard.sh"`
  Exit 0 lets `gh pr merge --merge` go; exit 2 names what to fix. A user who merges it
  themselves must use a merge commit.
- **After.** `unwatch_pull_request` once the PR closes.
  - Merged: `git switch <integration branch>`, `git fetch`, then
    `git merge --ff-only origin/<integration branch>`. If you committed since the PR opened, that
    refuses: use a plain `git merge origin/<integration branch>`, never a rebase. Mark `merged`,
    then clean up as in `## Worktrees`.
  - Squashed or rebased instead (`git merge-base --is-ancestor <branch head>
    origin/<integration branch>` fails): stop. The histories have diverged and `git branch -d`
    will refuse. Show the user both and ask how to reconcile; never force.
  - Closed unmerged: no cleanup. Keep the worktree and branches, set the story `blocked`, escalate.
- **Sprint boundary.** The last `merged` marks, the retro and the completion report are still local.
  Ask the user: push the integration branch, or open one `pm/state-sprint-<n>` PR for them.
- Never push without the user's request.

## Evidence and secrets
- Running-app evidence comes from `preview_*` or `device_*`, used by the verifier or a builder
  asked for evidence. Screenshots go under `docs/evidence/<story-id>/`.
- Anything only the user can give, a token, login or pairing code, comes through `request_secret`.
  Never put a secret in a file, a brief or the log. Every soul tells its child to stop and ask for
  one; answer with only what `request_secret` returns (a `secretRef`, or a `delivery: "file"` path).
