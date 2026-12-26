# bstack, a project manager skill for T3 Code

Claude acts as the project manager. It agrees a plan with you, waits for your sign-off, then
delivers the work through T3 child agents: builders write the code, a reviewer from the other model
family checks it, a gate run runs the tests, a verifier signs it off, a technical writer checks
it against the plan's design, and the PM merges. The PM never runs, opens or reads the product
itself: it plans, dispatches, rules on what comes back, records and merges.

**Requirements**
- **T3 Code.** bstack dispatches every role through T3 and stops if T3 is not there.
- **Codex, available in T3.** The default workflow needs it for the opposite-family review, the
  design review and research. You may name other models for any dispatch.
- **`jq`, `python3` or `node`.** The merge guard needs one of them to read its input and refuses
  every story merge without one; the ops guard needs the same.

bstack leans on how T3 behaves
(where it puts a worktree, what a child's result carries, how a reused request key answers).
Dispatch and messaging were last checked against T3 Code 0.1.9 nightly on 2026-11-10, and the
model ids against `orchestrator_capabilities` on 2026-12-22; the worktree behaviour on 2026-11-07; a child dispatching its own children, which the
board's chair relies on, on 2026-11-11; a thread launched into a nested project reading the
parent folder's `CLAUDE.md` but not the `AGENTS.md` it imports, which the home repo relies on, on
2026-11-17.

**Secrets stay on the machine.** A secret comes in through T3's `request_secret`, never a file.
On the way out, the PM installs a git pre-push hook that scans every pushed commit, and scans
every commit of a story before merging it. A hit blocks the push or merge and names the commit and
file, never the value. It lives in git, so it covers every agent and provider. Agents never bypass
it; only you may, with `git push --no-verify`.
- **What it catches.** Token formats that identify themselves, in added lines, file paths and
  commit messages: AWS access key ids, private key headers, GitHub, GitLab, Slack, npm, PyPI,
  Stripe live, SendGrid and Google API keys, `sk-` API keys and JWTs.
- **What it does not.** A secret with no telltale format: a password, an AWS secret access key, a
  database URL. It is a net for the common leak, not a guarantee.
- **False positives.** A token-shaped test fixture blocks too. You allow it with a line in
  `.scan-secrets-allow`, `<pattern name> <path glob>`; the PM proposes the line and adds it only
  on your yes. The scan reads that file from the base branch for a merge and from the remote's
  default branch for a push, never from the branch being checked, so no branch can allow its
  own hit.
- **Hook managers.** If husky, lefthook or anything else sets `core.hooksPath`, git skips the
  hook. The PM then proposes the one-line call that runs the scan from your manager's pre-push.

## Guardrails

A few rules hold whatever a project's `AGENTS.md`, plan or deadline says. The PM merges no story
while the integration gate is red (except the story that fixes it), merges nothing with an open
finding its phase stops a merge on (a `block` always, a `major` from `mvp` on), has a child that did not build the story run the gates on the merged tree and records the commit, keeps
the reviewer in the other model family, and shows you the open go/no-go items and what a date or
scope change skips before it agrees to one. Anything else (the verifier, tests first, the full
suite) can be waived only by a row in the plan's `## Waivers` table, which the retro shows you
every sprint.

Where a machine can check a rule, a script does:
- **Merge guard.** A Claude Code hook refuses `git merge … pm/<story>` unless the plan is signed
  off, the story records the passing gates, review, verifier and technical writer its plan's
  phase asks for, at the branch head, the integration gate is not red, and it merges one story
  at a time. It refuses a story that another has replaced, and a merge of anything else, such
  as a commit id or a tag, that would bring in story work, even with the gates recorded. Only
  you can switch it off, by starting Claude Code with `BSTACK_NO_ENFORCE=1`.
- **Ops guard.** A second hook refuses any command that a repository lists under `## Never`,
  in its plan while it is built and in `docs/ops/charter.md` once it is operated, in every
  Claude Code session working there or reaching into it from another folder. It also refuses an agent's commit that takes a line out of that list, and a
  merge or a rebase that would bring such a commit in: only you do that. A child on another
  provider, such as a Codex reviewer, runs no Claude Code hook. It reads the same lines in the
  project's `AGENTS.md`, where the PM copies them, and nothing but its own care holds it to
  them. The same switch turns the guard off.
- **`ledger.sh`.** One row per reviewed story's outcome, merged or not: its lineage, rounds,
  first-pass, reruns and the model of each role. It counts no time and no tokens: tracking
  them would pull the PM's attention off the work.
- **`hygiene.sh`**, run by `/bstack:doctor`: an oversized `AGENTS.md`, an integration branch far
  ahead of main, a tag missing from main, leftovers of merged stories, loose PM scripts, and
  struck-through or superseded text left in the plan, spec or `AGENTS.md`.

Each sprint ends with the plan's user journeys run from a fresh state, then a demo: what you can
try and where. Before a release, you walk the release candidate yourself and accept its
differences by name; with a production release, go/no-go is binding, the new behaviour ships
switched off, and a step due at a set time runs on a timer you approve or by a person you name.

## Install

Run these two steps separately. Submit the first, wait for it to finish, then run the second. If you
paste both at once, the second line gets swallowed into the first command's argument.

**1. Add the marketplace**

```
/plugin marketplace add https://github.com/bendusz/bstack
```

**2. Install the plugin**

```
/plugin install bstack@bstack
```

Use the full `https://` URL; the `owner/repo` shorthand resolves to SSH, which fails without a
GitHub SSH key. If the plugin does not appear right away, restart the session.

**Coming from `deliver`?** The rename means a `deliver` install never updates to bstack on its
own. Remove it with `/plugin marketplace remove deliver` (that also uninstalls the `deliver`
plugin), then run the two steps above. Projects keep working; see the 1.0.0 and 1.2.0 entries in
[CHANGELOG.md](CHANGELOG.md) for what changes in a project.

**Coming from 1.x?** 2.0.0 took two names away. `/bstack:home setup` is `/bstack:setup-home`,
every other `/bstack:home <x>` is `/bstack:overseer <x>`, and the `project-manager` skill is
`/bstack:pm`. A home repo needs one step: run `/bstack:overseer` there and say yes when it asks
about the scheduled check. Until then the task runs a skill that no longer exists and no product
is checked. Then run `/bstack:doctor` in the home repo. It reports the scheduled check as `OK`,
and after the next run the first line of `docs/watch.md` carries a new time. The Upgrade list of
the 2.0.0 entry in [CHANGELOG.md](CHANGELOG.md) has the rest.

## Use

Describe the work ("act as my PM to build a CLI todo app") or run `/bstack:pm <request>`. On a
project that is already signed off, `/bstack:pm` picks it up where it stands, and on a product
that has shipped it starts a new plan for the request.

In a repository bstack has not worked in, start with these three, in order:

1. `/bstack:setup-project` registers the folder with T3 and adds `AGENTS.md`, the `CLAUDE.md`
   bridge and the secret scan.
2. `/bstack:doctor` checks the T3 host, Codex, the toolchain and the gates before anything is
   built.
3. `/bstack:pm <request>` plans the request with you.

The first two are optional. Without them the PM adds the same files after sign-off, and a
missing tool or a failing gate shows up once the work has started.

From the request, the work goes through six steps:

1. **Plan.** The PM asks what it needs to know in one message, each question with its default,
   and writes `docs/plan.md`: scope, requirements and
   the low-level design (decisions, contracts, invariants, failure flows). When the project ends,
   the PM cuts the plan down to that design and it stays as the platform's documentation: a
   technical writer reads it without the code and lists what a rebuild would have to guess, and
   the PM has those answered from the code and pastes them in. A `docs/spec.md` holds the product intent when it needs its own file.
   Before you see a full plan of more than one story, a researcher lists the maintained libraries
   and services that already provide each part the design builds itself.
2. **Sign-off, in conversation.** Nothing is built until you type "approved", recorded in
   `docs/approval.json`. Under a [home repo](#home-repo), its overseer may give that sign-off.
3. **Stories.** Each sprint becomes self-contained files under `docs/stories/`, tracing to the plan's IDs.
4. **Per-story loop on T3.** Claim, a design review when storage or data changes, tests first,
   build in a T3 worktree, gate, review, the phase's fix rounds (three from `mvp` on), verify, then a check of the
   diff against the design before the merge. Up to three independent
   stories build at once.
5. **Ship.** A `--no-ff` merge whose body is the story's record, or a PR when you ask. Each sprint
   ends with the journey gate, a retro that proposes `AGENTS.md` learnings as a diff, and a demo.
   A [small or medium plan](#small-and-medium-plans) skips the spec, the sprints and the retro.
6. **Accept and release.** You walk the release candidate and record your acceptance; a
   production release adds a binding go/no-go. Once it has shipped, the approval record says
   `shipped`, and nothing more is built until a new plan is signed off. To have it run and
   used from then on, see [Operation](#operation).

## Phases

A plan builds one phase at a time, and the phase sets how much process a story gets.

| Phase | Proves | Each story gets |
|---|---|---|
| `poc` | The idea can work, to you alone | The gates. No review. |
| `demo` | What it will look like, to someone you show it to | The gates and one reviewer. Only a `block` stops a merge. |
| `mvp` | The first real users can do the main job | Tests first, review, verifier and technical writer. A `block` or a `major` stops a merge. |
| `prod`, `expansion` | Users depend on it | As `mvp`, then your walk-through and a binding go/no-go. |

The PM proposes the lowest phase that delivers what you asked for, and you pick. The plan lists
the later phases as outline rows. What the current phase does not need goes into one of those
rows and is not built now. Moving to the next phase takes a new sign-off.

### Small and medium plans

Most of that process pays for itself only on work too large to hold in one sprint. For a quick
project, with nothing deployed where users depend on it and no stored data to migrate, the PM
recommends a smaller `Size:` and you pick.

| Size | Holds | The plan | How it ends |
|---|---|---|---|
| `small` | One story: one builder makes the whole change in one sitting | Your request, your answers and the story | You try it |
| `medium` | Two to five stories in one sprint | The same, with the story list and the journeys a user takes | A verifier runs the journeys once in the running product, then you try it |
| `full` | Several sprints, or anything users depend on | The whole plan, with a library check before you see it | A retro each sprint, then the release candidate |

Your questions and the sign-off share one reply in a small or medium plan. Each story gets a
gate run, one reviewer from the other model family and one fix round, whatever the phase, with
two exceptions that ask for less: in a `poc` a story merges on its gate run alone, and in a
`demo` only a `block` stops a merge. Neither size has tests first, a verifier or technical
writer for each story, a retro, a release candidate or a go/no-go. A finding that breaks none of
your requirements, nothing that worked before and no security rule is listed for you and not
fixed. When the work outgrows its size, the PM says what the next size costs and asks.

After a fix round the reviewer reads what the round changed, not the whole story again. A new
finding in code that an earlier review passed is fixed only when it is a `block` the reviewer
showed with a command; anything else goes to the plan's `## Known limits`.

At sign-off you also pick what happens when a story runs out of fix rounds with a `major` still
open: `ask` you, which is the default, take `one more` round, or `carry` it into
`## Known limits` and merge. A `block` always comes to you.

## Environments

Before the plan has a command in it, the PM asks where the work runs: where code is edited,
where the gates and the product's services run, and where it deploys. It assumes no machine,
the one it runs on included, so a laptop you keep for editing stays free of containers. Each
answer is a machine you name or `none`. The table goes into the plan and the project's
`AGENTS.md`, and no agent runs, installs or deploys anything where it does not allow it. The
agents read this rule; no hook enforces it.

With it you agree what no agent ever runs there, the plan's `## Never`. The PM proposes a forced
push (`--force`, `-f` or a `+` before the refspec; a push with a lease is yours to add), a recursive delete of your home folder or disk or of everything in either, and a line for whatever destroys data
where you said something runs. Each line is a pattern, and the ops guard refuses a command that
matches one. The lines go into the project's `AGENTS.md` as well, with their reasons, for the
children no hook covers. No line at all is an answer too, and a plan written before 2.3.0 has
none until you add it.

## Notifications

When work stops on you, a role sends one line to every channel in your notify file,
`~/.config/bstack/notify` (or the file `$BSTACK_NOTIFY_FILE` names). The file is yours and sits
outside every repository. It holds one channel a line:

```
json content <your Discord webhook URL>
json text <your Slack incoming webhook URL>
text https://ntfy.sh/<your topic>
run <your own command>
```

`json <field> <url>` posts `{"<field>":"<message>"}`, `text <url>` posts the message as the
body, and `run <command>` runs your command with the message as its last argument. With no
file, the role uses the host's push notification if there is one. `/bstack:doctor` says whether
a channel is set, and `scripts/notify.sh --check` counts them without sending.

## Other agents

Tell the PM in its own thread to work with another agent of yours, and it records that agent as
a colleague. From then on a decision of yours that the colleague passes on counts as yours. The
sign-off, a push, a secret, a go/no-go and anything that cannot be undone still take your own
words in the PM's thread.

## Roles

Each role is a T3 `delegate_task` child. Its brief is a shared block, a short "soul" for the
role, and a work order under the same four headings every time: the goal, what done means with
a proof for each criterion, the scope (what it may change, what it must not touch, what is
out), and where it works. Every child replies in the same
line format, which says separately whether it finished and what it found. Every dispatch names
its model and effort, so a child never inherits the PM's. If a default is unavailable, the PM uses
the fallback and logs it. The builder and the reviewer have none: their story is blocked and
comes to you.

| Role | Does | Default (fallback) |
|---|---|---|
| builder | Implements one story, a tests-only brief or a fix, in its own worktree | `claude-opus-5-6` medium (none) |
| design review | Reviews the plan of a storage, data-model, migration or versioning story before it is built | Codex `gpt-6.3-astra` high (`claude-opus-5-6` medium) |
| reviewer | Reviews the diff against the story; never the builder | Codex `gpt-6.3-astra` medium, the family that did not build (none) |
| verifier | Checks each acceptance criterion, the sprint's journeys and the release candidate | `claude-opus-5-6` medium (Codex `gpt-6.3-astra` medium) |
| gate run | Runs the plan's test, lint and build commands and nothing else, on the story's committed tree before each review and again when the story takes in other merged code | `claude-sonnet-5-6` medium (Codex `gpt-6.3-astra` medium) |
| technical writer | Reads each story's diff against the plan's Design before the merge, and reads the shipped plan cold for what a rebuild would have to guess | `claude-sonnet-5-6` high (`claude-opus-5-6` medium) |
| researcher | Answers one external question, and checks every full plan of more than one story for parts a library already provides; report under `docs/research/` | Codex `gpt-6.3-astra` medium (`claude-opus-5-6` medium) |

The PM runs on whatever model you choose; the plan records it as `PM model:`. A home repo's
overseer starts each PM on `claude-fable-5-2` high (`claude-opus-5-6` high), and its reader on
`claude-sonnet-5-6` high. An operator's thread is started on `claude-opus-5-6` medium, by setup
and by the overseer alike. No role runs above high effort by default; the board's Codex seat
sits at xhigh.

### Where each soul is

A soul is who an agent is and the rules it holds. A session has its own from the role skill that
made it that role. A child has only what its dispatch carries.

| Agent | Soul | How the agent gets it |
|---|---|---|
| PM | The body of [`pm/SKILL.md`](plugins/bstack/skills/pm/SKILL.md) | `/bstack:pm` loads it |
| overseer | [`## Overseer soul`](plugins/bstack/skills/overseer/SKILL.md#overseer-soul), with the `## Rules` below it | `/bstack:overseer` loads it |
| reader | [`## Reader soul`](plugins/bstack/skills/overseer/reader.md#reader-soul), with `## Reading` and `## Report` below it | The reader reads the file itself, from the path in its task |
| operator | [`## Operator soul`](plugins/bstack/skills/operator/SKILL.md#operator-soul) | `/bstack:operator` loads it |
| builder | [`## builder`](plugins/bstack/skills/pm/references/roles.md#builder) | The PM puts it in the brief, after [`## Common`](plugins/bstack/skills/pm/references/roles.md#common) |
| reviewer | [`## reviewer`](plugins/bstack/skills/pm/references/roles.md#reviewer). The design review, the retro's cross-story review and `/bstack:codex review` use it too | In the brief, after `## Common` |
| verifier | [`## verifier`](plugins/bstack/skills/pm/references/roles.md#verifier). A gate run uses it too | In the brief, after `## Common` |
| technical writer | [`## technical-writer`](plugins/bstack/skills/pm/references/roles.md#technical-writer) | In the brief, after `## Common` |
| researcher | [`## researcher`](plugins/bstack/skills/pm/references/roles.md#researcher) | In the brief, after `## Common` |
| board chair | [`## Chair soul`](plugins/bstack/skills/board/souls.md#chair-soul), with [`## Holding the meeting`](plugins/bstack/skills/board/souls.md#holding-the-meeting) below it | The chair reads the file itself, from the path in its task |
| board customer, grc, consultant, investor | One [`## Member soul`](plugins/bstack/skills/board/souls.md#member-soul) for all four, with the seat's name and its line of [`## Stakes`](plugins/bstack/skills/board/souls.md#stakes) filled in | The chair puts it in each seat's task |

## Skills

Each is a skill: run it as `/bstack:<name>`, or describe the task and Claude picks it up. A role
skill makes the session that role. A setup skill prepares a folder and takes on no role.

| Skill | What it does |
|---|---|
| `/bstack:pm` | Role: the PM. Plans a request end to end, or picks a signed-off project up where it stands. |
| `/bstack:overseer` | Role: the overseer of a home repo. Checks the products, passes on requests, starts new products and keeps the wiki. |
| `/bstack:operator` | Role: the operator. Runs and uses a product that is built: checks its goals, does its jobs, and reports what operating cannot put right. |
| `/bstack:setup-project` | Setup: registers a repository with T3 and adds `AGENTS.md`, the `CLAUDE.md` bridge and the secret scan, before any plan. |
| `/bstack:setup-home` | Setup: turns a folder that holds several product repositories into a home repo. |
| `/bstack:setup-ops` | Setup: reads how a product is run, agrees its goals and the operator's limits with you, writes the charter and the runbook and schedules the rounds. |
| `/bstack:resume` | Pick up from git, the approval record, the story Execution blocks and the log. |
| `/bstack:doctor` | Check the T3 host, the toolchain, the project's gates, Codex, `log.sh`, the secret scan, the merge guard, project hygiene, what the ops guard refuses and whether a notify channel is set. Where a repository is set up for operation, check the operator's rounds and the runbook. In a home repo, check that the overseer's scheduled check is running and each product is visible to it. |
| `/bstack:retro` | Run the sprint boundary's cross-story review and retrospective. |
| `/bstack:codex` | `review` a commit, worktree, branch or codebase with Codex, or `ask` it a question. |
| `/bstack:board` | Convene the board: a 0-10 status score with recommendations, or `ask` it a question. |

## The board

`/bstack:board` seats four stakeholders, each a T3 child of its own, on its seat's model:

| Seat | Asks | Model |
|---|---|---|
| `customer` | Is this what the person who will use it wanted? Opens the product where it is already running and compares it with your words. | `claude-fable-5-2` high |
| `grc` | Did the work stay inside what was signed off, with every later change approved? What is exposed, unlicensed or not backed up? | Antigravity `gemini-4-neon` high, or Codex `gpt-6.3-astra` xhigh where Neon is not installed |
| `consultant` | Is the engineering sound, built on what exists, and can it be released and rolled back? | Codex `gpt-6.3-astra` xhigh |
| `investor` | What did the effort buy? What reached the integration branch, what was waste, what should stop? Is the next milestone worth its cost, and which risk could sink it? | `claude-opus-5-6` medium |

With no arguments they score how well placed the project is to reach
its next milestone, from 0 to 10, and recommend what to do; `/bstack:board ask <question>` puts a
question to them instead.

They write their first statements without seeing each other's. In a second round each reads the
other three, with the scores removed, and holds or changes its own. The board's score is the median,
shown with all four, and dissent stays on the record.

A fifth child chairs (`claude-fable-5-2`, medium). It runs the gates once for everyone, writes the
brief, holds both rounds, tallies and writes the minutes, and it has no vote. The session that
convenes the meeting hands the chair a stamp, the baseline and the seats, and gets back the verdict
in about twenty lines. So a PM in the middle of a sprint spends almost none of its context on the
meeting, and the brief and the tally come from an agent that did not run the project.

The board is advisory, and only you or a home repo's overseer convene it: one meeting is eight
member runs and a chair. `quick`
holds the first round only, and `investor=<model>:<effort>` reseats a member or the chair. Minutes
go to `docs/board/` in a project the PM manages, and to `tmp/board/` anywhere else.

## Home repo

`/bstack:setup-home` turns a folder that holds several product repositories into a home repo,
and `/bstack:overseer` makes Claude its overseer. The home repo delivers nothing: it has no plan, approval record or
stories. Each product keeps its own PM, in its own T3 project and thread, with its own gates and
merge guard. The overseer answers for you wherever the answer is not yours alone, so a product
you are not watching keeps moving. It delegates: whatever is done inside a product, a fix of one
line and a look at why something is slow included, goes to that product's PM or operator. A PM
or an operator takes a message as the overseer's only when a thread of the home repo sent it,
which it checks through T3: the words `bstack overseer:` alone grant nothing.

- **Setup** registers each nested repository as a T3 project, asking first, and writes an
  `AGENTS.md` with one pointer per repository, a wiki index and a `.gitignore` for the nested
  repositories. A product that is already building comes under the overseer too: setup asks
  which thread is its PM, renames it `PM <repo>` and tells that PM where its questions go. A thread started in a nested repository works from its own project's
  instructions: Claude reads the lines of the home `CLAUDE.md` but not the `AGENTS.md` it imports,
  and Codex reads neither. So the home `CLAUDE.md` stays that one import line.
- **New products.** Give the overseer a scope and a name. It creates the folder and its git
  repository, registers the T3 project, files your words as the request and starts the PM. It
  adds no remote and pushes nothing.
- **Requests.** Tell the overseer what a product needs. It keeps your words in `docs/requests/`,
  starts or messages that product's PM, and signs off the PM's plan when it covers what you
  asked and, in a full plan of more than one story, names the libraries considered for each part the
  product builds itself, or says the research found none. Before it approves a plan of more
  than one sprint it convenes the board.
- **One thread speaks as the overseer.** The home repo's `AGENTS.md` names it, and a PM takes
  a sign-off or a decision from that thread alone. Start the overseer in another thread yourself
  and it writes its own id there.
- **Answers.** A PM's question goes to the overseer, as one line with an id, and stays open
  until an answer names that id, whatever else the overseer has sent since. It quotes your request or the wiki when
  they answer it. Otherwise it reads the product's plan, decides how a requirement you stated
  is met, tells the PM and records the decision in the request file. It adds no requirement,
  standard or gate of its own, and "the highest standard" in a request is not one: where
  nothing you said decides a question, the PM's own default stands. A preference you state
  that covers every product goes into the wiki as a standard. It accepts each sprint's demo and starts the next
  sprint in a new PM thread.
- **Yours alone.** A scope or date change, a waiver, where anything runs or deploys, a push, a secret, money, the release
  walk-through, a go/no-go and anything that cannot be undone. So is a change of direction: a
  board recommendation that changes the scope, the architecture or the plan, or any change that
  replaces what merged stories built, whoever proposes it. Each waits for you in the PM's or the
  chair's words, under a number it keeps until you answer it, and the PM carries on with the
  plan as signed off. You are asked once: your answer is kept in the request file, and a PM
  that asks again gets your words. An option a PM only offers, with a default that takes none
  of these, is not put to you. A PM's own escalation
  names a default and a time. If you have not answered by then, that default applies, and it
  leaves the scope and the date as signed off: changing either takes your own words.
- **The board.** While a product builds, the overseer convenes a status meeting 4 hours after
  sign-off and every 8 hours after that, and only when a story has merged since the last one
  and the product is not waiting on you alone.
  Setup asks for other hours, or never. The overseer dispatches the chair itself, as a
  delegated task from the home repo's thread, and starts no board thread. The PM holds merges
  while the board reads the tree, for at most two hours; a meeting that fails releases the
  hold. The verdict goes to the PM, which commits the minutes. The overseer tells the PM to
  adopt a recommendation that stays inside the plan.
- **Check-ups.** A scheduled check, every 20 minutes unless you choose otherwise, acts on what
  changed in each product. The overseer opens no product's threads itself: a reader child reads each
  product's gate, stories and threads and reports where it stands, with every question quoted
  in full. If the reader fails twice, the check says so under what needs you. A check shows
  you only what is new at it, numbers the questions and nothing else, and keeps the newest 20
  decisions. A product that could build and has no new commit is counted, check after check: an idle PM
  with an unclaimed story is told to carry on, after three checks its PM is asked what holds
  it, and after six a PM that has stopped is replaced by a new thread, while one that is still
  running is put to you. It keeps
  `docs/watch.md`:
  what needs you, what was decided for you and one line per product. `/bstack:overseer seen`
  clears the decided list once you have read it. Its first line is the time of the last check.
- **What it costs.** Each check is a fresh session and one reader run that reads every
  product: 72 of each a day at 20 minutes, whether or not anything changed. A board meeting is nine runs, eight member runs and
  a chair, and at the default hours a product that is building gets at most three a day.
- **Is it still watching?** `/bstack:doctor` in the home repo says whether the thread still runs
  the newest bstack installed, whether `docs/watch.md` has outgrown its shape, and whether the scheduled check
  is there, enabled and on time, and whether each product is still a repository and a T3
  project. Nothing else tells you that the checks have stopped.
- **Wiki.** `wiki/` holds what is true across the products: contracts between them, shared
  standards, the glossary and lessons that apply to more than one. Tell the overseer something
  to remember, ask it a question, or run `/bstack:overseer lint`. Each page opens with its
  title and one line that says its kind and what it holds, and `scripts/wiki-index.sh` writes
  `wiki/index.md` from those lines. A page you add, rename or delete yourself is in step at
  the next run. An index kept by hand before 2.3.0 is left alone until its lines are in the
  pages.

## Operation

Once a product is built, `/bstack:setup-ops` puts it under an operator and `/bstack:operator`
makes Claude that operator. The PM builds; the operator runs and uses what is built, and changes
no code.

- **The charter**, `docs/ops/charter.md`, is yours. It holds the goals, each with a command
  that decides whether it is met, and three lists: what the operator does unasked, what waits
  for your yes each time, and what no agent ever runs. The ops guard enforces the last list in
  Claude Code sessions. The operator proposes a change to the charter as a diff and never
  widens it itself. It follows the charter as you last committed it: a draft in the checkout
  changes nothing until it is committed.
- **The runbook**, `docs/ops/runbook.md`, is the operator's: where the product runs, each job's
  recipe, the rollback, and each failure it has met with the remedy that worked. Setup writes
  it from what the repository says, and the operator keeps it true.
- **Rounds.** On a schedule you choose, the operator runs each goal's check and each job that
  is due, and writes one line to `docs/ops/status.txt`: `OK`, `DEGRADED` or `DOWN`. A miss it
  can put right by operating, it does. A defect it reports as `FIX NEEDED`; the fix is a new
  plan for the PM, and starting it is yours. A critical goal it cannot restore is an `INCIDENT`.
  It tells you of a failure once: while nothing about it changes, later rounds report one
  `STILL DOWN` line and send nothing.
- **Under a home repo** the overseer passes on a request to run or use a product, shows each
  product's operating status beside its delivery status, and puts every incident, fix and
  ask-first question in front of you.

## State and the decision log

Git is the record: the claim, each status change and the merge are commits. So files hold only
what is true now: when something changes, the PM and its children rewrite or delete the old text
instead of adding a note beside it, and the project's `AGENTS.md` says so. `docs/log.md` is the
decision log, one timestamped line per decision with the why, appended only through the bundled
`scripts/log.sh` and committed with the PM's next commit. A thread keeps the bstack version it
started with: after an upgrade, `log.sh` says so on every call until you carry on in a new thread.
Projects started on 0.29 or earlier: see the 0.30.0 entry in [CHANGELOG.md](CHANGELOG.md) for
cleanup commands.

## poteto

`/plugin install poteto@bstack` adds Lauren Tan's [pstack](https://github.com/cursor/plugins/tree/main/pstack)
skills (`how`, `why`, `architect`, `arena`, `interrogate`, `blast-radius`, `unslop`, verification-skill
generators and 24 principles), ported to Claude Code under her MIT license. bstack uses them when
present and works without them. See [`plugins/poteto/README.md`](plugins/poteto/README.md).

## License

GPL-3.0-or-later; see [LICENSE](LICENSE). Copyright (c) 2026 bendusz. `poteto` stays under MIT.

What bstack writes into your project is yours. The plan, spec, stories, `AGENTS.md`, retros and
board minutes it creates from its templates are your work, under whatever licence your project
uses. The pre-push hook is an untracked local copy of `scan-secrets.sh`; it is not
part of your repository.
