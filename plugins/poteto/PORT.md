# Port record

Upstream: `https://github.com/cursor/plugins`, directory `pstack`, commit
`f99500fad55ea7f3fd1e54fc392364c0762321bc` (pstack 0.15.51). Ported 2026-12-15. The last commit
under that head to change `pstack` is `aa9d1dfec8a1e0a24e6cd71fb4f85d8ce66e75cb`.
Earlier syncs: `60c641e4fad674784b30abcf9f8915dea39df38d` on 2026-08-19,
`bdf7aa355337897f167153e05069aca505dae17c` (pstack 0.14.3) on 2026-08-26 and
`978ca6e9c0e012047cd5058b8e829240336e704e` (pstack 0.15.17) on 2026-10-11. Every bundled skill
directory was re-copied from `f99500f` and re-patched, so the whole bundle reflects that commit.

Skills bundled: 45

`.github/scripts/check.sh` reads the line above and fails if the directory count differs. Keep it
current.

## Patch classes

1. **Models.** `claude-fable-*` to `fable`; `claude-opus-*` to `opus`; `gemini-*` to `sonnet`. The
   effort and speed suffixes (`-high`, `-xhigh`, `-fast`) are dropped, and so is the sentence that
   takes a subagent's reasoning level from `poteto-mode`. Only `arena` names models: its runners
   are `fable`, `opus` and `sonnet`, its judge pool `opus` and `sonnet`. Upstream's own Claude Code
   adapter (`docs/harness/claude-code.md`) runs a non-Claude seat on the session model. The port
   gives that seat `sonnet`, so the three default runners are three models; `arena` may still
   repeat one, or fall to the closest tier, as its own text says. Upstream has no OpenAI
   seat. Should it add one: `gpt-*` to "the OpenAI Codex CLI, when installed", skipped when absent.
2. **Subagent parameters.** `subagent_type: generalPurpose` to `general-purpose`; `readonly: true`
   and "readonly judge" to `subagent_type: Explore`. No bundled skill spawns a role that needs MCP
   tools. Should one return, it stays on `general-purpose` with a note that `Explore` strips MCP
   access.
3. **Config lookups.** Sentences reading `~/.cursor/rules/pstack-models.mdc` removed; inline default
   stands. The role-line names, the `auto` / `inherit-parent` aliases, and the slug-family fallback
   go with them. One fallback sentence remains at each spawn, starting "If the Task tool rejects a
   model alias".
4. **Paths.** `.cursor/skills/` to `.claude/skills/`. `~/.cursor/plugins/` and Cursor's
   `agent-transcripts/` occur in no bundled skill. Should they return: `~/.claude/plugins/`, and
   `~/.claude/projects/<slug>/<session>.jsonl` with `<session>/subagents/agent-<id>.jsonl`.
5. **Tool names.** `/visualize`, a command pstack does not ship, to "your charting skill, if one is
   installed". Cursor's `create-skill` and `AskQuestion` occur in no bundled skill. Should
   `create-skill` return: "your skill-authoring skill, if one is installed".
6. **Namespacing.** Slash references in descriptions and bodies to `/poteto:<name>`.
7. **Skills that call skills.** Upstream sets `disable-model-invocation: true` on every skill, and
   under Claude Code the Skill tool then refuses a skill another skill asks for. Where a bundled
   skill runs another, one sentence after the call tells the model to read that skill's `SKILL.md`
   in the folder beside it and follow it.
8. **The deliberate break.** Upstream's two formal-verification skills forbid editing product
   code and then have the agent break the code to prove the check can fail. One added sentence
   in each puts that break in a scratch worktree, so the user's checkout is never changed.

## Patches by skill

Every bundled skill is one `SKILL.md`, except `create-verification-skill` (with
`references/feature-map-example/`) and `typescript-best-practices` (with `references/patterns.md`).
Upstream deleted the `references/` of `how`, `why`, `architect`, `interrogate` and `reflect`, and
they are gone here too.

| Skill | Files | Classes | Notes |
|---|---|---|---|
| `how` | `SKILL.md` | 2 | The one subagent runs on `Explore`. Upstream names no model for it, so the port names none. |
| `arena` | `SKILL.md` | 1, 2, 3, 6, prose | Runners on `general-purpose`, judge on `Explore`; `/poteto:arena` in the description. Upstream's rule that the judge is never from the parent's vendor became "never on the parent's model", because every seat here is one vendor. The sentence pointing at `poteto-mode`'s Subagents section is removed. |
| `interrogate` | `SKILL.md` | 2, 3, 7 | "four changes" became "three changes": the read of the `interrogate reviewers` line is removed, so adversaries take `arena`'s runners, which is upstream's default for both roles. Adversaries on `general-purpose`. It names `in-your-own-words`, which is why that skill is bundled. Class 7 after that call covers it and `arena`. |
| `architect` | `SKILL.md` | 6, 7 | `/poteto:architect` in the description. The sentence of class 7 after its call of `arena`. |
| `reflect` | `SKILL.md` | 4 | The two destinations it shows before approval are `.claude/skills/<skill>/` and `~/.claude/skills/<skill>/`. |
| `ketchup` | `SKILL.md` | 5, 6 | `/poteto:ketchup` in the description and body; the `/bro` link text became `/poteto:bro`; both `/visualize` mentions. |
| `create-verification-skill` | `SKILL.md` | 4, 6 | Output path `.claude/skills/verify-<app>/`; `/poteto:create-verification-skill` in the description; `/poteto:maintain-verification-skill` in step 5. |
| `maintain-verification-skill` | `SKILL.md` | 4, 6 | Target path `.claude/skills/verify-*/`; `/poteto:maintain-verification-skill` in the description; `/poteto:create-verification-skill` in the intro and step 0. |
| `create-formal-verification-skill` | `SKILL.md` | 6, 8, prose | `/poteto:create-formal-verification-skill` in the description; `/poteto:maintain-formal-verification-skill` in the hand-off. The TLA+ paragraph told the generated skill to read results with `/statechart`. It now says so only when upstream's `statechart` skill is installed, says that skill is not bundled, and carries no link to it. |
| `maintain-formal-verification-skill` | `SKILL.md` | 6, 8 | `/poteto:maintain-formal-verification-skill` in the description; `/poteto:create-formal-verification-skill` in the intro and step 1. |
| `technical-writing`, `in-your-own-words`, `sharpen`, `reframe` | `SKILL.md` | 6 | Description only. |
| `benchmark-checklist` | `SKILL.md` | prose | Names two upstream `poteto-mode` playbooks (Perf issue, Hillclimb). One added sentence under "Other perf material" says they are upstream-only. |
| `unslop` | `SKILL.md` | deviation | The port drops `disable-model-invocation: true` so `unslop` keeps auto-loading, because `technical-writing`, `teach`, and `blast-radius` tell the model to apply it. Description and body are upstream's. |
| `teach` | `SKILL.md` | 7 | The sentence of class 7 after "Those are real skill invocations", for `how` and `why`. |
| `blast-radius` | `SKILL.md` | 7 | The sentence of class 7 in step 6, for `arena`. |
| `typescript-best-practices` | `SKILL.md` | 7 | The sentence of class 7 after "Apply the **type-system-discipline** principle skill first". It carries upstream's single-line `paths: ["**/*.ts", "**/*.tsx"]` and `disable-model-invocation: true` as shipped. |
| `principle-explain-the-number` | `SKILL.md` | 7 | The sentence of class 7 after the link to `benchmark-checklist`. |
| `why`, `bro`, the other 23 `principle-*` | none | none | Byte-identical to upstream. |

Upstream sets `disable-model-invocation: true` on every skill bundled here. The port takes that
everywhere except `unslop`, so `how`, `why`, and `typescript-best-practices` do not trigger on their
descriptions (the last still loads by `paths:` if the host honours it under that flag).

## Excluded upstream skills

| Skill | Reason |
|---|---|
| `poteto-mode`, playbooks, `poteto-agent` | Orchestration entry point built on "never block on the human"; conflicts with bstack's sign-off gate. Also depends on `cursor-team-kit`, Graphite, Bugbot, and the `pstack-models.mdc` rule. |
| `swarm` | Built on Cursor cloud workers (`environment: "cloud"`); bstack's parallel stories on T3 worktree children cover the shape. |
| `figure-it-out` | bstack's spec, plan, and stories pipeline is the same role; depends on `poteto-mode` and `show-me-your-work`. |
| `show-me-your-work` | A second decision trail next to bstack's own merge commit bodies; bstack's decision log (`docs/log.md`) covers its log-audit idea. |
| `recall` | `/bstack:resume` and T3 thread history cover PM-managed work; needs the transcript-path patch for anything else. |
| `tdd` | Conflicts in name and default with the superpowers TDD skill; bstack's tests-first builder brief covers TDD-red. |
| `no-comments`, Comment Sicko | Taste; needs an agent file. |
| `automate-me`, `setup-pstack` | Cursor `create-skill` and `pstack-models.mdc` mechanisms. |
| `correct` | Commits fixes to the product and writes a rule table into the agent instruction file on its own. Under bstack the PM changes no product code, and `/bstack:retro` proposes `AGENTS.md` learnings as a diff for approval. |
| `no-prose` | Deletes prose from `AGENTS.md`, `CLAUDE.md` and skills, which bstack writes and its roles read; its ablation step is `poteto-mode`'s Eval playbook. |
| `statechart` | A TypeScript program of 498 files with its test corpus, which installs TLC, Java and Lean through mise. This plugin ships prose only. |
| `ketchup-video` | Renders a subtitled video and embeds it in the chat. Claude Code has no renderer for it, and a terminal shows no video. |
| `poteto-help` | An index that routes into `poteto-mode`, its playbooks and `setup-pstack`, none of which are bundled. |
| `make-bot-ui` | Grok Bot webhook tooling. |
| Benny automations | Cursor automations; a Claude Code equivalent would be a rewrite. |

## Re-sync recipe

1. `git clone --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git` and
   `git sparse-checkout set pstack`. Drop `--depth 1` to diff against the previous pinned commit.
2. Copy each bundled skill directory over `plugins/poteto/skills/<name>/`, deleting files upstream
   removed. Check that every skill a bundled skill names is bundled or patched out.
3. Re-apply the patches in the table above. `grep -rnE '\.cursor|grok-4|sol-max|thinking-max|generalPurpose|pstack-models|agent-transcripts|create-skill' plugins/poteto/skills`
   lists what regressed, and `check.sh` runs the same grep. It misses a model slug, `readonly` and
   a command pstack does not ship, so also run
   `grep -rnE 'claude-(fable|opus|sonnet|haiku)-|gemini-|gpt-|readonly|inherit-parent|poteto-mode|/visualize' plugins/poteto/skills`.
   What stays: three `readonly __brand` lines in `typescript-best-practices`, which are TypeScript,
   and the port's own sentence in `benchmark-checklist`.
4. Update the SHA and pstack version at the top of this file and in `.claude-plugin/plugin.json`.
   Upstream's version is in `pstack/plugin.json`.
5. Run `bash .github/scripts/check.sh` from the repository root.
