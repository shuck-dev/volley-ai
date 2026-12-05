# Handoff 2026-12-05: arc cap and math docs

## Where the work is
The volley main tree is on `feature/1046-arc-step`, the branch of **#1359** (SH-526, "fix: an arc never climbs past its cap"). That PR is draft, MERGEABLE, and CI is green at `3458a44f`. Its battle is done: three reviewers, the code-quality one requested changes, and they are fixed. The verifier said ac_satisfied. The bot review has **not** been fired yet. I held it for the SH-646 regression check (cleared: #1359 cannot cause a drop) and then for the math docs, which are landing in this same PR.

The tree has **uncommitted docs** under `docs/math/`, `docs/INDEX.md` and `docs/court/INDEX.md`. Jade (docs-tender) is mid-restructure there; see In flight.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1359 | Arc apex hard cap, re-solved every frame in `ArcMath.arc_step`, plus the Math docs | Battled, verifier passed, bot review not fired | Commit Jade's docs, check them, fire the bot review, then Josh playtests and merges (closes SH-526) |

Merged today: #1349–#1357, #1355, #1356. SH-620 and SH-601 are Completed.

## Waiting on Josh
- #1359: playtest and merge, once the bot review is fired.
- Over-the-wall feature ticket: three answers before it is filed (who throws the ball back, what state it returns in, solo, partner or both).
- Whether to add tests pinning SH-601's ACs (he has not asked).
- The agent-definition gate: the reconcile skill says Josh applies agent diffs, but memory-keeper edits them. Which wins?
- `agents/primary/dispatch.md` says "commit and push are Josh's", which clashes with today's rules.
- `~/.config/opencode/opencode.json` holds plaintext API keys. Flagged, not touched.
- Run `/hooks` once to load the battle-reminder PostToolUse hook.
- SH-628 "Invisible Right Wall" (cycle 19) may be stale now that the wall is the painted garden wall.

## Next up
1. Finish #1359: when Jade reports, read the math pages, check the worked numbers, commit, check mergeable, and fire the bot review.
2. The Math docs go on as concept pages grouped by maths domain: `docs/math/<domain>/<idea>.md`, for readers with no maths background. This round covers geometry, calculus, motion and numerical methods. Growth and scaling comes later, as its own docs PR.
3. Main stream after SH-526: the cycle 18 leftovers are SH-581 Court Refactor (Medium), SH-603 and SH-564 (Low). Cycle 19 holds SH-645 and SH-646 (bugs filed today, not fixed, per Josh) plus the upgrade tickets. Josh picks; don't assume an order.

## In flight / uncommitted
- **Jade (docs-tender)** is writing the math pages in the main tree. It got three successive briefs: concept pages for non-experts, then grouped by domain folder. The old flat pages (`vectors.md`, `angles-and-trig.md`, `constant-speed-arc.md`, `curves-and-turning.md`, `rates-and-steps.md`, `logarithms.md`) may still be in `docs/math/` beside the new `geometry/`. Check that only the domain layout survives before committing.
- Stashes are all from before today (the 1278 menu re-save, the 1074 cheater, a main WIP). Untouched.
- About 20 old minion worktrees sit under `volley-worktrees/`. None is from today, and none was cleaned; some may hold unpushed work.
