# Handoff 2026-12-06: kit size and HUD readouts

## Where the work is
Josh's main tree is on `feature/1306-hud-readouts` (SH-630, GitHub #1306), cut from main at `c10428c3`. There are no commits on it yet. I had only read the code before stopping, and nothing is written. SH-630 is in cycle 18, which ends 2026-12-08.

The plan, not yet started:
- A small base class `UpgradeReadout extends Label` with `@export var upgrade_key`. It shows the label once that upgrade is owned and listens to `upgrade_level_changed`.
- `scripts/court/volley_counter.gd`, `personal_best.gd` and `soul.gd` extend it. Each overrides `_ready` and calls `super()`.
- Three one-level upgrade `.tres` files with temp icons. The PIL recipe is in `/tmp/claude-1000/s/169832258762/scratchpad/kit_icon.py`.
- Set `upgrade_key` on the three labels in `scenes/court.tscn`.
- The upgrade screen keeps its own soul display (`upgrade_menu.gd` `soul_label`), so hiding the court soul readout is safe.
- Placement and costs are a proposal only: Soul and Volley Count under Movement Speed, Personal Best under Volley Count, costs about 10, 20 and 40. State them in the PR for Josh to tune.

The only uncommitted file is `scenes/court.tscn`: the editor added `uid://dy6p4pqo6w2tv` to the wall reference. #1377 makes the same change, so it merges clean. Stage by path, never `-A`.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1376 | `ci`: the "Build, then use" spacing rule in `check_gd_spacing.py`, 9 fixes, CODE_STYLE | CI green. code-quality review was dispatched and its result hadn't come back | Read the review. If it approves, fire the bot review. If Josh says go on `add_child` isolation, the same minion adds it here and it gets a re-review |
| #1377 | `chore`: UIDs on path-only refs (wall, miss_zone) | godot-scene approved, CI green, bot APPROVE fired | Josh merges |

Merged today: #1370 (Godot 4.7.2), #1372, #1373 (SH-637 Kit Size), #1374, #1375. SH-636 and SH-637 are Completed.

## Waiting on Josh
- **`add_child` spacing rule.** Proposal: a blank line on both sides of `add_child`, `add_sibling` and `reparent`, with consecutive calls kept together. Measured at 60 insertions across 20 files. He asked "what do you think" and I recommended yes. No go yet.
- **Automation Loop spike draft** ("Ball Handling Automation", for Create Automation Loop): no go yet.
- **BallManager split ticket**, drafted by a minion and titled "Ball Ownership and Placement": no go. Two open calls: where `get_default_ball_launch_velocity` goes, and whether to keep the old-save criterion.
- **Kit capacity cast:** whether to switch `int()` to `roundi()` in `BallKit.get_capacity`.
- **Code-comments skill:** whether to add the engine reason. `##` on a `_private` function shows it in the help page (`editor/doc/editor_help.cpp:1392`).
- **Skills symlink:** whether to fix `.claude/skills`, whose relative path doesn't resolve inside `volley-worktrees/`.
- **Upgrade Ideas doc:** whether the soul buy time note should point at SH-638.
- **Checker tests:** `.ci` has no test harness, so #1376's checker has only throwaway tests. A Python runner is Josh's call.

## Next up
SH-630, on the branch above. After it, by priority:
- SH-646 Balls Drop Mid-Rally (Medium). The trace is in the Linear doc on the ticket. First step: retest on main.
- SH-628 Invisible Right Wall (Medium). It may be stale.

## In flight / uncommitted
- No minions running when written, except the code-quality reviewer on #1376. It reports to a session that is ending, so the next session re-dispatches one reviewer if #1376 has no verdict.
- About 25 worktrees sit under `volley-worktrees/`. This session's: build-then-use-spacing, ext-resource-uids (both open PRs), and loose-ball-spawn, paddle-export-order and remove-venue-bound-draw (all merged, safe to remove). The rest predate today and may hold unpushed work.
- Stashes are all from before today and untouched.
- Godot 4.7.2 is the system editor, pinned (`IgnorePkg = godot`). The engine source and docs checkouts are on 4.7.2 and 4.7.
