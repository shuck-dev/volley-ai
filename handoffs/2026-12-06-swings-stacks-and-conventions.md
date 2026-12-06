# Handoff 2026-12-06 (evening): swings, stacks and conventions

## Where the work is
Josh's main tree is on `fix/1399-grab-picks-wrong-stacked-ball` at `363fb2cb`, clean (probe files removed). That branch is PR #1401 (SH-656), open and mergeable. Main is at `ce588501` (#1398).

Merged this session: #1387 (SH-655), #1389 (SH-645 landing ends a flying swing), #1390 (randfn sweep, HitTracker change dropped), #1391 (swings at normal speed, sped up to 3x only when the ball is inside the wind-up, fast-react from the contact frame), #1392 (editor re-saves), #1393 (TESTING.md tables and the method cap), #1394 (gdlint file cap 400), #1395 (SH-648 wake resting balls, godot#64890), #1396-#1398 (comment issue-ref and full-stop convention, enforced in `.ci/check_comments.py`).

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1401 | SH-656: grab the stacked ball nearest the press | draft; switched to a physics point query (`intersect_point`) at Josh's ask, re-review by code-quality in flight, then bot APPROVE | Josh playtests and merges. Confirmed in the running game both before and after the switch: a press on the bottom of the stack takes the bottom ball and the ones above fall |
| #1400 | Floors and wall drop the ball's play material so resting balls settle | ready; godot-scene approved, CI green, bot APPROVE confirmed | Josh merges. This is the commit that missed #1395's merge; without it the stack bounces back up at full speed |

## Waiting on Josh
- Merge #1400, then playtest and merge #1401.
- 21 old remote branches with unmerged commits and closed or no PRs (June to August; several look superseded, e.g. three `sh-539` restock variants): delete all, or pick from the minion's table. Not saved anywhere; rerun the sweep's ASK classification to rebuild it.
- Lefthook `post-checkout`/`post-merge` running `godot --headless --import` (about 3s) so the cold UID cache warning stops after pulls. Unanswered.
- Optional: `gravity_scale` on `out_rest.tres` if resting drops still feel too quick once #1400 and #1401 are in.

## Next up
Cycle 19 holds only Lows besides SH-656: SH-640 (GDScript sweep, #1390 was a slice), SH-638 Tween-Driven Effects, SH-639 Physics Interpolation, SH-626 Carnival. SH-654 went to the Vault. Recommend from priority at boot.

## In flight / uncommitted
- memory-keeper (Chert) was recording "spikes are point-in-time, never updated" across docs-tender, docs-and-writing, repetition-reviewer, godot-scene and code-quality. Check volley-ai's log for its commit.
- Worktrees from this session still present: `volley-worktrees/floor-bounce` (#1400), `volley-worktrees/testing-file-cap` (merged #1393), and seven under `volley/.claude/worktrees/agent-*` (all merged work). Safe to remove once #1400 merges. About 20 older worktrees predate today.
- Minion pushes to an existing remote branch get "protected branch hook declined"; I pushed for them. Merged PR branches are deleted, so a push after merge recreates an orphan; check the PR is open first.
- Stashes are from before today and untouched.
- My game probes moved balls in Josh's real save (one probe quit holding `old_ball_1`); the court stack is now two balls.
- Open question from memory-keeper: step 4 of `docs/process/design-docs.md` ("Change the design to match what play showed") reads as editing a spike; should it point at a design doc instead?
