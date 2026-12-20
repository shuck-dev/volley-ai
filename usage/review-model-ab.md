# Model trials: review A/B and Gru on Sonnet

**Both trials run from 2026-12-20 to 2027-01-20.** On or after 2027-01-20, Gru brings Josh the full read for both: Gru's model, and per reviewer Haiku or Sonnet. Josh decides. Until then the running summaries below update as they go. Josh, 2026-12-20: "trial will last for one month".

This file holds three sections: the review A/B, the Gru trial and the model checks.

# Review A/B: Sonnet and Haiku

In every battle from 2026-12-20, each checklist reviewer that fires (`gdscript-conventions`, `godot-scene`, `asset-pipeline`, `copy-reviewer`, `save-format-warden`) and the `verifier` run twice in isolation: once on Sonnet, once with the per-call `model: "haiku"`. The rule lives in the `battle` skill, step 2. Gru updates the running summary after every battle in the trial and appends one row per pair to the ledger below.

## Running summary

Battles so far: 0. Pairs so far: 0.

| Reviewer | Sonnet real caught | Sonnet missed | Sonnet false | Haiku real caught | Haiku missed | Haiku false | Current read |
|---|---|---|---|---|---|---|---|
| gdscript-conventions | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| godot-scene | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| asset-pipeline | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| copy-reviewer | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| save-format-warden | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| verifier | 0 | 0 | 0 | 0 | 0 | 0 | not yet |

Current read is one of: looks safe on Haiku, not yet, not safe.

### Notable misses

None yet. Each entry: PR, reviewer, model, one line.

## Ledger

| Date | PR | Reviewer | Sonnet findings | Haiku findings | Real | Haiku missed (Sonnet caught) | Sonnet missed (Haiku caught) | Sonnet false | Haiku false |
|---|---|---|---|---|---|---|---|---|---|

# Gru trial: Sonnet against Opus

Josh starts trial sessions with Gru on Sonnet 5.5 at medium effort, to compare them with the Opus baseline. At the start and at the end of each trial session, Gru asks Josh for his Settings > Usage reading. No reliable source publishes how each model weighs against his plan limits, so these readings are the comparison. Gru fills the session's row at session end, while writing the handoff, and updates the running summary with it. The full read is due on or after 2027-01-20 (top of file). The rule lives in `trunk_dev_cycle/feedback_what_to_delegate.md`.

Josh uses three accounts, each with its own session and weekly limits. Every usage reading names its account, and readings from different accounts do not compare. A comparison is valid only between sessions on the same account. Josh, 2026-12-20: "im using 3 different accounts".

Columns:

- **Triage misses.** An issue or PR Gru should have surfaced and did not.
- **Josh's corrections.** The count, then one line each.
- **Rework commits.** Commits that redo work from the same session.
- **Opus escalations.** The count, then each trigger.
- **Read.** One line.

## Running summary

Sonnet sessions so far: 0. Opus sessions so far: 1 (the baseline).

## Sessions

| Date | Gru model | Usage at start | Usage at end | Triage misses | Josh's corrections | Rework commits | Opus escalations | Read |
|---|---|---|---|---|---|---|---|---|
| 2026-12-20 | Opus 5.5 (baseline) | not taken | not taken | 1: SH-795 not surfaced at boot | 6: commands run in the foreground; the art PNG rule; the artifact refresh; artifact versions; the missing GIF; the C++-syntax parse error | 16 on #1728 after its first push: 18 commits in 6f3ef173..origin/feature/1693-volume-settings, 16 fix or refactor, 2 feat Josh asked for (hover bubble, cog motion) | 0: Gru was itself on Opus | Baseline for the Sonnet sessions. |
| 2026-12-20 | Sonnet 5.5 | account not yet named: 5h session 57% used (resets 3:20pm), week 48% used (resets Dec 25, 6pm), taken after boot and one reply, so the session figure includes earlier Opus work; this session alone $0.39 (Sonnet 5.5: 26 input, 4.2k output, 770.7k cache read, 68.0k cache write, $0.3914; Haiku 5.5: 1.2k input, 16 output, $0.0001; 92% of input from cache, 11 requests). Last 24h, approximate, this computer, includes the Opus session: subagents infra-implementer 11%, memory-keeper 6%, update-config 1%, code-quality 1%, pr 1%, gdscript-implementer 1%, battle 1%; skills /pr 3%, /code-style 3%, /claude-api 1%, /freesound 1%, /battle 1%; linear MCP 3%. /usage flagged infra-implementer's model for a check | pending | 0 so far | 0 so far | 0 so far | 0 so far | Open. |

# Model checks

Subagents have been found running on a different model than the one set. That finding is from third-party research. Gru checks that each minion ran on its intended model at three points: after the first battle on any new model setup, whenever the Haiku A/B runs and whenever an Opus escalation runs. Each minion's `subagents/agent-*.meta.json`, under `/home/josh/.claude/projects/-home-josh-gamedev-volley/<session>/`, names its `agentType`, its codename in `description`, and its `model`. The `"model"` on each assistant message in the matching `.jsonl` transcript confirms it. Gru logs one row per check.

| Date | Trigger | Minions checked | Intended model | Ran on | Match |
|---|---|---|---|---|---|
| 2026-12-20 | Gru Sonnet trial start, `/usage` flagged infra-implementer at 11% | 30 infra-implementer runs from the last two days, across 7 sessions | sonnet (`agents/claude/infra-implementer.md`) | claude-sonnet-5-5 in every meta.json; transcripts of the two from the last session (Vic, Wren) also read claude-sonnet-5-5 | Yes |
