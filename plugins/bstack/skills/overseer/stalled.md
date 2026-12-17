# A product that has not moved

The overseer reads this at a check when a product has a story building or to build and the
reader's report shows no commit since the last check.

## Still
A product moves when any of its branches gains a commit: `moved:` is the time of the newest one.
Its watch line keeps that time as `moved <time>` and beside it `still <n>`, the checks in a row
at which it could move and did not. It has not moved when `moved:` is no later than the line's
time. A line with no time yet counts as not moved, from `still 0`.
- It can move when its record says `approved`, a story is building or can be built, and no
  `Needs you` question holds that story.
- It moved, or it cannot move: `still 0`, and nothing below applies. A product that waits only
  on the user is not still.
- It could move and did not: add one, whether its PM thread is running, idle or failed. A thread
  that is running says only that a turn is open, and one that is idle may be waiting on a child
  that died.

Act on the count, once at each check:
1. **1 or 2.** A PM that is idle or failed, with a story it can build that nobody has claimed
   (the reader's `not started` names them in the plan's order; whether the first can be built
   is the PM's to answer):
   send `bstack overseer: nothing holds <story>: carry on.` Otherwise leave it: a build may be
   under way.
2. **3, 4 or 5.** At 3, whatever the PM's state, send
   `bstack overseer: no commit since <moved time>, three checks. Say in one line what holds <story>, or carry on.`
   What it answers is a question like any other (rules 5 and 6).
3. **6.** Telling it has not worked, so change who is told.
   - The PM thread is idle or failed: launch a new `PM <repo>` thread (rule 1) with
     `/bstack:resume bstack overseer: no commit since <moved time>. Carry on from the record with <story>.`
     and list `<repo>: no commit since <moved time>, new PM thread started` under
     `Decided for you`. The count stays: the new thread's first commit sets it to 0.
   - The PM thread is running: a second PM beside it would build the same stories twice, and
     you cannot stop a thread. It goes under `Needs you` with its number (rule 5), and the user
     is notified: `<repo> has had no commit since <moved time> and its PM thread is still running. Stop that thread and I start a new one from the record?`
4. **12.** A new thread did not move it either: `Needs you`, with what each thread last said.

Log each act. Getting a product moving is never a reason to do its work (rule 1).
