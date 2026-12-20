# Handoff 2026-12-20: volume settings and swarm models

**Update, end of session:** #1728 merged as 513c4123 and SH-795 is Completed; the main tree is on main, branch deleted. OpenCode now runs the cycle-capacity hook (volley-ai 223f8b6..01375f7, reviewed); Josh sets LINEAR_API_KEY in OpenCode's environment and should rotate the Linear key exposed from ~/.config/opencode/opencode.json. Both model trials run to 2027-01-20 (ledger usage/review-model-ab.md). The sections below predate the merge.

## Where the work is

The main tree is on `feature/1693-volume-settings` at 68904b57, the branch of #1728 (feat: open volume settings from a cog in the top-right corner), for SH-795 (Volume Settings), linked `closes`. SH-795 reads Challenged in Miss Piggy. CI is green on 68904b57 and it is MERGEABLE. The bot APPROVE fired on 68904b57; `reviewDecision` reads empty, as it has on every bot approval. Josh has not playtested or merged it.

What #1728 holds: a cog top-right (temporary art, `assets/ui/settings/settings_cog.tmp.png` and its shadow, 68x68 @2x, crisp edges, SVG sources skip-imported) that opens a volume bubble with a speech tail on hover, pins on click, closes on leave (0.12 s) or Escape, no bubble animation; the cog turns and leans. Sliders play live while dragged and save on drag end or when the bubble hides. Ambience bus routed through SFX. Its one artifact, "Volume settings bubble", is at version 4 with a GIF of the turn.

## Open PRs

| PR | What | State | Next |
|---|---|---|---|
| #1728 (feat: open volume settings from a cog in the top-right corner) | Cog and volume bubble | Approved, CI green, mergeable | Josh's playtest and merge; then confirm SH-795 moved to Completed |

Merged this session: #1726 (shellcheck 0.12 bump, with my warning fixes), #1724, #1725, #1727 (dependabot), #1729 (fix: generate mipmaps for Sam's sprites and sample them; SH-749 Completed).

## Waiting on Josh

- #1728 playtest and merge. A merge watcher was running; a restart kills it, so check by hand.
- Volume sliders are linear amplitude through `linear_to_db`: offered a perceptual curve, unanswered.
- Gru-on-Sonnet trial: he chooses Sonnet at restart (`/model sonnet`). Ask him for the Settings > Usage reading at start and end.

## Next up

1. Verify #1728's merge, then the Gru-trial row (see swarm below).
2. SH-805 (Overnight Bug Bot Go-Live), Ready, now in Nigel: port onto a fresh branch from main the hook set, hooks preflight and read preflight still on the old `feature/1710-bug-bot-memory` branch, plus my local 4052e82b (diagnosis to Linear). Per the design doc the diagnosis is a comment, not a document; and the summary wrote "document written" before writing it. Do not dispatch the bot until the hook-preflight change lands.
3. Follow-ups: `docs/process/art/tech-pipeline.md:37` says UI glyphs stay vector, contradicting the PNG-only rule; the asset-pipeline reviewer has no check for SVGs used in-game; Sam's 24 uncompressed frames are about 169 MB with mipmaps, worth a Web-build look.

## Swarm models (decided today)

- Opus escalation by per-call override for five triggers (design call, three-plus systems, bug after two passes, design/rule/plan review, core feature change with gdscript-implementer on Opus).
- Sonnet/Haiku A/B on every battle's checklist reviewers and verifier, at medium; ledger and running report in `volley-ai/usage/review-model-ab.md`; tally after about ten battles.
- memory-keeper and sleeper stay on Opus; everything at medium; `low` only for pure lookups (design-doc-reader). Optimise for time as well as cost.
- Gru trial: one ledger row per session (model, triage misses, corrections, rework, escalations, usage readings); today's Opus session is the baseline. Check from usage logs that minions ran on the intended model.
- Research: `/home/josh/gamedev/volley-ai/scratchpads/research/2026-12-20-swarm-model-choice.md` (gitignored, local only).

## In flight / uncommitted

- memory-keeper runs landing `effort: low` on design-doc-reader and the Gru-trial ledger section; `trunk_dev_cycle/feedback_what_to_delegate.md` was uncommitted in volley-ai mid-run. Check both landed (golden log) before trusting the ledger.
- Worktree `/home/josh/gamedev/volley-worktrees/bug-bot` on `feature/1710-bug-bot-memory`, local commit 4052e82b, not pushed (SH-805 above).
- Cycle-capacity hook now skips finished issues (volley-ai 4405fba, 2807f16, 629a97f).
- No stash. volley-ai `usage/usage.jsonl` modified, not mine.
