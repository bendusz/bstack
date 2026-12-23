# bstack

A Claude Code plugin marketplace: `plugins/bstack` (the T3-first project manager skill) and
`plugins/poteto` (Lauren Tan's pstack skills, MIT). The plugin is prose and templates, eight
scripts, two hooks and an eval suite.

## Commands
- Test: `bash .github/scripts/check.sh` (conventions, shellcheck when installed, script tests)
- Lint: `N/A`
- Build: `N/A`
- Run: install the marketplace into Claude Code under T3 Code.

## Layout
- `plugins/bstack/skills/<name>/SKILL.md`: every skill, invoked as `/bstack:<name>`.
  - Role skills make the session a role and hold its soul in their body. `pm` is the project
    manager, with ten `references/` (planning, phases, scaffold, loop, roles, host, state,
    retro, and acceptance and release, loaded only when a release is cut). `overseer` runs a home
    repo over several product repositories; `skills/overseer/reader.md` holds the soul, the
    reading and the report of the reader, the child that reads the products for it, and
    `skills/overseer/board.md` how it convenes and closes a board meeting by dispatching the
    chair, `skills/overseer/operating.md` how it passes work to a product's operator, and
    `skills/overseer/stalled.md` what it does with a product that has not moved. `operator` runs
    and uses a product that is built, inside the charter under its `docs/ops/`.
  - Setup skills prepare a folder and take on no role: `setup-project`, `setup-home` and
    `setup-ops`.
  - The other entry points are resume, doctor, retro, codex and board. `board` keeps
    its chair and member souls and each seat's stake in `skills/board/souls.md`, which the chair
    child reads; a seat's model is in the board's `SKILL.md`.
- `plugins/bstack/templates/`: the artifacts the skills create in a project or a home repo.
- `plugins/bstack/scripts/log.sh`: appends a timestamped line to a project's `docs/log.md`, or
  with `ops` to the operator's `docs/ops/log.md`. It also says when a newer bstack is installed
  than the one the session loaded.
- `plugins/bstack/scripts/scan-secrets.sh`: blocks token formats in added lines; the project's
  pre-push hook and the PM's merge-time check.
- `plugins/bstack/scripts/merge-guard.sh`, run by `hooks/hooks.json` on every Bash call: refuses
  a story merge without sign-off, without the recorded gates, review, verifier and technical
  writer that the plan's phase asks for, or on a red integration gate, and a merge that brings
  in story work under any other name, such as a commit id.
- `plugins/bstack/scripts/notify.sh`: sends one line to the channels in the user's own notify
  file, which sits outside every repository. The roles call it when work stops on the user.
- `plugins/bstack/scripts/ops-guard.sh`, run by the same hook file: refuses a command that the
  committed `docs/plan.md` or `docs/ops/charter.md` lists under `## Never`, and a commit, merge
  or rebase that would take a line out of that list. `--list` prints the patterns it enforces
  and `--try` says what they would do with a file of commands.
- `plugins/bstack/scripts/wiki-index.sh`: writes a home repo's `wiki/index.md` from the line
  under each page's title, so the overseer keeps the pages and never the index.
- `plugins/bstack/scripts/ledger.sh` (a row per reviewed story) and `hygiene.sh`
  (`/bstack:doctor`'s machine checks).
- `plugins/bstack/evals/`: the scenarios of `docs/evals.md` that `claude plugin eval` runs, one
  folder a row, each a `prompt.md` and its `graders/`. `docs/evals.md` `## The suite` says how
  to run them.
- `plugins/poteto/`: the ported pstack skills, with their LICENSE and attribution.
- `.github/scripts/check.sh`: the convention checks below; it runs `test-scripts.sh`, the
  regression tests for the plugin's scripts. `.github/workflows/check.yml` runs it on Linux and
  macOS while GitHub Actions is on for the repository.
- `GLOSSARY.md`: the words this repo uses with one meaning. Use them as defined; a term that
  turns out to mean two things is settled there.
- `docs/evals.md`: the pressure scenario behind each rule, with its result without and with the
  rule. `docs/prior-art.md`: what the design draws on. `docs/review-calibration.md`: why one
  reviewer is the default.

## Conventions
`check.sh` enforces these; run it before every commit:
- `plugin.json` version equals the top CHANGELOG heading.
- Every bstack `SKILL.md` stays under 16,000 characters, leaving headroom under Claude Code's
  20,000-character re-attachment cut after compaction.
- Token budgets: `pm/SKILL.md` at most 7,150 bytes, `acceptance.md` and `release.md`
  at most 4,096, and each role's dispatch (`## Common` + soul + header) under the limit `check.sh`
  holds for it.
- Every `references/*.md` and every template a skill or reference names exists, and so does
  `skills/board/souls.md` with its two souls, the chair's procedure and one stake for each seat
  that has a target in the board's `SKILL.md`. The member soul is its last section, because the
  chair pastes it to the end of the file. `skills/overseer/SKILL.md` has its soul, tools and
  rules sections, `skills/overseer/reader.md` its soul, reading and report sections, and
  `skills/overseer/board.md` its convene and close sections, and
  `skills/overseer/operating.md` and `skills/overseer/stalled.md` one section each.
- Every folder under `plugins/bstack/evals/` is named `s<row number>-<slug>` after a row of
  `docs/evals.md` and holds a `prompt.md` and at least one grader.
- Entry points are skills under `skills/<name>/SKILL.md`, each with `name` equal to its
  directory, a `description`, and the child guard as the first line of its body. The plugin has
  no `commands` directory.
- `${CLAUDE_PLUGIN_ROOT}` appears only in a `SKILL.md` body and `hooks/hooks.json`, where Claude
  Code substitutes it. References and templates write `<plugin>`, which every skill defines, and so does
  `overseer/board.md`; `souls.md`, `reader.md`, `operating.md` and `stalled.md` name no plugin path.
- Every model id in the plugin and the README is in `check.sh`'s pinned list: full ids such as
  `claude-opus-5-6`, never a moving alias.
- Every T3 tool the plugin or the README names is in `check.sh`'s pinned list too. A name with
  an underscore in backticks is one of those tools or one of the record fields listed beside
  them, so a misspelt tool fails the check instead of the agent that reaches it.
- The eight scripts in `plugins/bstack/scripts/` are the only code in the plugin, each executable
  with LF line endings, and `hooks/hooks.json` runs `merge-guard.sh` and `ops-guard.sh`.
  Maintainer scripts live under `.github/scripts/`.
- poteto keeps its MIT LICENSE and attribution, and `PORT.md` states its skill count.

A reviewer still checks these by hand:
- A model id added to the pinned list exists in `orchestrator_capabilities`, and a tool added
  to its list is one T3 Code offers.
- Files say what is true now; git keeps what was. When a change makes text false, outdated or
  duplicated, rewrite or delete it in the same commit and fix what points to it. Never add a
  correction, a dated note or a replacement section beside old text. One home per fact; link to
  it. The commit message says what changed and why.
- `CHANGELOG.md` is the one chronological file: a new entry goes on top, and an unreleased entry
  is edited in place as the release changes.
- A change to any plugin script comes with a case in `test-scripts.sh`. No plugin script branches
  by OS or leaves anything behind outside the repository it runs in.
- A skill change comes with a pressure scenario run without and with it, and its row in
  `docs/evals.md`. A rule whose scenario passes without it is not added. When the row has a case
  under `plugins/bstack/evals/`, the case changes with it.

## Gotchas
- `plugin.json` version must equal the top CHANGELOG heading.
- `${CLAUDE_PLUGIN_ROOT}` is not a shell variable and is not substituted in files Claude reads
  with a tool, so a reference that used it would hand the PM a broken path.
- `test-scripts.sh` builds its fake tokens at run time. A token-shaped literal anywhere in this
  repository would trip the scan it tests.
- `.gitattributes` pins `*.sh` to LF for the plugin's scripts; Windows checkouts rely on it.
- The scripts and the hook must run on macOS's bash 3.2: no `case` inside `$( … )`, no `{fd}`
  redirections, no `mapfile`. `test-scripts.sh` runs under `set -o pipefail`, so capture output
  before you grep it.
