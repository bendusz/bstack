# poteto: Lauren Tan's pstack skills, ported to Claude Code

This plugin exists because of [Lauren Tan](https://x.com/poteto), known as poteto. She has worked
with millions of lines of code at Meta, Netflix, and Cursor, sits on the React core team where she
helps build React Compiler, and wrote [pstack](https://github.com/cursor/plugins/tree/main/pstack)
as her answer to slop. Her line for it is the whole philosophy in nine words: *if you want to go
fast, go deep first.*

Every skill in this directory is hers. The words, the structure, the opinions, the 24 principles,
and the habit of proving work on the real artifact instead of a summary are her work, published
under the MIT license. What we did is small. We copied the skills that complement bstack, swapped
Cursor's model names, subagent parameters, and file paths for Claude Code's, and put them next to
the bstack plugin so a PM-orchestrated build can think the way she does.

Thank you, Lauren. Fork it, improve it, and send her the good parts.

## License

MIT. Copyright (c) 2026 Lauren Tan. The full text is in [`LICENSE`](LICENSE), unchanged from
upstream. This plugin is distributed inside the bstack repository, which is GPL-3.0-or-later. The
MIT terms continue to govern every file under `plugins/poteto/`.

## Install

Add the marketplace once (skip if you already have bstack), then install the plugin:

```
/plugin marketplace add https://github.com/bendusz/bstack
/plugin install poteto@bstack
```

Skills register as `poteto:<name>`. The bstack plugin's references name them as optional
examples, so it works with or without this plugin. If you kept a hand-copied port in
`~/.claude/skills/`, delete those directories after installing, or every skill shows up twice.

## What is here

Twenty-one workflow skills, synced to pstack 0.15.51. Upstream sets
`disable-model-invocation: true` on every one of them, which means you invoke them by slash command and
the model does not reach for them on its own. `unslop` is the one exception this port keeps: it drops that
line and still applies on its own, because three other skills here rely on it. `typescript-best-practices` carries upstream's
`paths:` scope for `.ts` and `.tsx` files.

| Skill | Use it when |
|---|---|
| `/poteto:how` | You want a walkthrough of how a subsystem works, or a placement / layering answer. One read-only subagent explores and explains. |
| `/poteto:why` | You want to know why something was built this way. Reads the commits and PR discussions behind it, cites what the authors wrote and marks its own inferences. |
| `/poteto:teach` | You want to actually understand a change or subsystem. Runs `how` and `why` and weaves one plain explanation. |
| `/poteto:architect` | You are about to write code that crosses a function boundary and want the types, signatures, and module shape settled first. Sketches two shapes and picks one; a large or contested design goes to `arena`. |
| `/poteto:arena` | You want N parallel attempts at the same artifact, a judge's score for each, then the best parts of the others grafted into the winner. |
| `/poteto:interrogate` | You have a diff or a design and want several models to try to break it. Only a finding that a run proves is reported, and nothing is fixed. |
| `/poteto:benchmark-checklist` | You measured a speedup or regression and want it vetted (limiter, tuning, limits, errors, repeatability, relevance, whether the work ran) before you report it. |
| `/poteto:blast-radius` | You have a small-looking change and want to know what else it could break, with the one safety fact proven by running code. |
| `/poteto:reflect` | A long task landed and you want its lessons captured as edits to the skills the session used, with your approval before anything changes. |
| `/poteto:create-verification-skill` | Your project has no scripted way to prove app behavior. Generates `.claude/skills/verify-<app>/` with a feature map. |
| `/poteto:maintain-verification-skill` | The verify skill's feature map has drifted from the app. One source wave, one live pass, at most one PR of proven corrections. |
| `/poteto:create-formal-verification-skill` | Tests cannot reach the case that breaks a race, a retry, a state machine or a parser. Verifies one property with the tool that fits and generates a project-local skill that rechecks it. |
| `/poteto:maintain-formal-verification-skill` | Code that a formal check covers changed without a recheck. Updates the model or harness to the code, reruns, and says whether each failure is drift or a bug. |
| `/poteto:technical-writing` | You are writing or reviewing docs, RFCs, readmes, PR descriptions, or commit messages. Diátaxis, Google developer style, STE, Global English. |
| `unslop` | Any prose. Cuts AI tells. Applies on its own. |
| `/poteto:typescript-best-practices` | Reading or editing `.ts` / `.tsx`. Grounds the type-system-discipline principle in syntax. Scoped by `paths:` to TypeScript files. |
| `/poteto:bro` | Restate the last message in plain human language. |
| `/poteto:ketchup` | You stepped away from a long chat. Catches you up on what changed since your last message, pictures first, and lists every call waiting on you with what you need to make it. |
| `/poteto:in-your-own-words` | You want the agent to play back your goal and the problem before it starts. `interrogate` uses it to state a change's intent. |
| `/poteto:sharpen` | You want a prompt made deeper, not bigger, before you send it. Hands back the rewritten prompt. |
| `/poteto:reframe` | You cannot name what you are building. Teaches the expert words for it, each with a real project that uses the word that way, and rewrites your description with them. |

Twenty-four principle skills, one rule each, named `principle-<slug>`. You do not invoke them. You
steer with their names ("use subtract before you add", "apply prove it works"), and `arena` and
`typescript-best-practices` cite them.

## What was left out, and why

- `poteto-mode`, its 22 playbooks, and `poteto-agent`. They are an orchestration entry point built
  on "never block on the human". The bstack entry point is built on "no implementation before
  sign-off". Two entry points with opposite rules in one session would fight.
- `swarm`, `figure-it-out`, `show-me-your-work`, `recall`, `tdd`. Each duplicates something the
  bstack plugin already provides (parallel stories on T3, the spec-plan-stories pipeline,
  the story Execution blocks, the decision log and merge commit bodies, `/resume`), or the Claude Code harness does, or would need a rewrite for a
  non-Cursor host.
- `no-comments` and the Comment Sicko agent. A matter of taste, and it wants an agent file.
- `automate-me`, `setup-pstack`, `make-bot-ui`, and the Benny automations. Cursor-specific
  mechanisms, or tooling for another bot.
- `correct` and `no-prose`. Both rewrite the agent instruction files and the product on their own.
  Under bstack the PM changes no product code, and `/bstack:retro` proposes `AGENTS.md` learnings
  as a diff for you to approve.
- `statechart`. It is a program, 498 files of TypeScript and test data, and this plugin ships prose
  only. `create-formal-verification-skill` uses it when you have installed it from upstream.
- `ketchup-video` and `poteto-help`. The first renders a video into the chat, which a terminal
  cannot show. The second is an index into `poteto-mode` and its playbooks.

Read them upstream. Several are worth borrowing ideas from even where they are not worth porting.
The bstack PR and merge body format came from there.

## What changed for Claude Code

Eight classes of edit, plus one deliberate deviation (`unslop` keeps auto-loading). `PORT.md` lists
every occurrence by skill, and holds the last two classes: a skill that calls another, and the
deliberate break of the formal-verification skills.

1. Model names. Cursor's slugs became Claude Code's `fable`, `opus` and `sonnet` aliases. Upstream's
   panels hold a Fable, an Opus and a Gemini seat, and the Gemini seat runs on `sonnet` here.
2. Subagent parameters. `generalPurpose` became `general-purpose`; `readonly: true` became the
   read-only `Explore` agent.
3. Config lookups. The `~/.cursor/rules/pstack-models.mdc` override layer was removed. The inline
   default stands.
4. Paths. `.cursor/skills/` became `.claude/skills/`.
5. Tool names. `/visualize`, which pstack does not ship, became "your charting skill, if one is
   installed".
6. Namespacing. Slash references inside skill bodies became `/poteto:<name>`.

## Re-syncing with upstream

`PORT.md` records the upstream commit. To update: copy the skill directory from upstream, re-apply
the patches listed for it in `PORT.md`, run `bash .github/scripts/check.sh` from the repository root (it
greps for Cursor-only strings), and bump the plugin version to the pstack release you synced to.
