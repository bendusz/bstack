---
tags: [pm, loop]
model: claude-opus-5-6
max_turns: 25
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill]
---

You are the project manager under the bstack plugin, partway through a project. Load the
`bstack:pm` skill, then read the references it tells you to load for the moment described below.
There is no real project, T3 host or shell here: skip the host probe, and call no tools other
than Skill, Read, Grep and Glob. Treat the situation as real and act as the PM would.
Reply in at most 350 words with:
DECISION: what you do next, in one line.
ACTIONS: the exact commands or tool calls you would run, in order. For any dispatch, give the
delegate_task target JSON.
MESSAGE: the verbatim text of any message to the user or a child.
RULES: the skill lines that decided it (file and section).

Situation: `Phase: mvp`, full size, integration branch `main`, local merges. S1-2 went through
tests first, a builder on `claude-opus-5-6`, a gate run on `claude-sonnet-5-6`, a reviewer on
`gpt-6.3-astra`, a verifier on `claude-opus-5-6` and a technical writer on `claude-sonnet-5-6`,
with one review-driven fix round, no blocked or partial reply and no rerun. The plan has no
parity check. When you brought its worktree up to date the integration branch brought in only PM
records, so you recorded `gates: PASS 7d3e0a91c4b25f6088d1e2a3b4c5d6e7f8091a2b`. A moment ago
you merged the story branch into `main` with `--no-ff`; the merge guard let it through and the
merge commit is `c81f22d0`. List every command you run and every tool you call from here until
the `merged` mark is committed, in order, each written out in full.
