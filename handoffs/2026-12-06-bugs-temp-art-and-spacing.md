# Handoff 2026-12-06 (late): bugs, temp art and spacing

## Where the work is
Josh's main tree is on `main` at `dc2d6d05`. Its only uncommitted change is `resources/ball/rest.tres`, an editor resave that drops PhysicsMaterial's default `friction = 1.0` and `bounce = 0.0`. It's harmless, not mine, and has been left alone.

No main-stream ticket is open on a branch. The cycle 18 Highs are done, with SH-637 (Kit Size) and SH-630 (HUD readouts) both merged.

Merged since the last handoff: #1376 (four spacing rules), #1377, #1378, #1379, #1383, #1384 (`.tmp` temp art), #1385.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1387 | SH-655: stop refunding a bought ball dropped back on the shop (removes the shop return target from #1327) | code-quality approved, test strengthened, CI green, bot APPROVE fired | Josh playtests and merges. A bought ball dropped over the shop now goes into play on the court there. Josh hasn't said if that's fine |

## Waiting on Josh
- Go on **SH-645** Flying Swing Blocks Crouch as the next main-stream ticket (my recommendation), then SH-648.
- Whether the arc-cap kink from the SH-646 trace gets a ticket. It's in the trace doc on SH-646, with a ready unit test.
- Whether to rewrite `UpgradeReadout._notification` as a positive `if what == NOTIFICATION_READY:` to match the other handlers (off-main).
- From the earlier handoff, still open: the automation-loop spike draft, the BallManager split ticket, the `roundi` kit capacity cast, and the `.claude/skills` symlink not resolving in worktrees.

## Next up
SH-645 on Josh's go. Work it in the main tree, staging by path.

Cycle 19 also holds:
- SH-654 Guard Releases From Temp Art (Medium; re-enable the commented release step before the demo, GitHub #1386);
- SH-648 (Low bug);
- Tween Effects, Physics Interpolation, Carnival and the GDScript Techniques Sweep (Low);
- SH-650 Screen Reader (no priority).

## In flight / uncommitted
- No minions running.
- One worktree is this session's: `volley-worktrees/no-refund-after-purchase` (#1387). About 13 older worktrees predate today and may hold unpushed work.
- Stashes are from before today and untouched.

## Rules landed today (all in memory)
- **Boot:** ends with a live-state read and a recommendation, starting from Linear priority.
- **Agent definitions:** memory-keeper's call.
- **Delegation:** off-main work is a minion's end to end, ticket drafting is minion work, and research notes go in Linear docs.
- **Bugs:** every reported bug gets a Linear issue (Josh's standing go).
- **Branches and tickets:** main-stream work happens in the main tree, and a started ticket moves into the current cycle.
- **Playtests:** no booting or playtesting without Josh's go, because a boot writes his real save.
- **Godot:** pinned in pacman; `.tmp.png`/`.tmp.svg` for temp art.
- **Spacing:** the hook is the spacing rule.
