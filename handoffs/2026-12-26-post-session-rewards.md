# Handoff 2026-12-26: post-session rewards

## Where the work is
- SH-675 (Post-Session Rewards), the first issue in Create Post-Session Loop. Josh marked Create Automation Loop Completed.
- #1802 (feat: play rallies out between sessions #1444) is approved on its head `0eb7e33f`, ready and green. It is linked as `contributes`. Its branch is in the main tree, `/home/josh/gamedev/volley`.
- Merged today: #1797 (bug bot), #1798 (partner AI), #1799 (Python test names), #1800 (`BallRally`), #1801 (partner page).

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1802 | Sam finishes rallies under way when the game closes, and the soul pays at launch | Approved, ready | On merge, check that GitHub issue #1444 stays open (below) |

## Waiting on Josh
- #1802 is approved. He may want to try it: autoplay on, a ball in play, close, reopen a few minutes later. No automated test covers the launch itself.

## Next up
1. **The feeder PR, once #1802 merges**, from main:
   - First move session recording out of `Court` into a `SessionRecorder` in the venue. Josh agreed.
   - Then the feeder's timed serves in `PostSessionSimulation`. A serve is one more timed event that appends a `Flight`, `hits_left` refills when a volley ends, and unserved balls stay loaded.
2. **The dog PR after it.** With all three owned, play runs for the whole absence, so long absences pay at an average rate. That PR finishes SH-675 and links as `closes`.
3. The rules live in the Linear document "Automation Plays On: build detail" on SH-675, corrected today.
4. SH-681 (Return Tag) still speaks of a pool, which no longer exists. Its criteria need rewording before it starts.

Josh's decisions on it today: no soul cap, no collecting and no burst. The personal best limit stays, and a volley closed on it plays one more rally. Only Sam can miss. The economy waits until the feeder and dog are in.

## Issue links on GitHub, half done
- Josh turned off "Auto-close issues with merged linked pull requests". #1802 ends `Closes #1444.` as a trial, and GitHub's sidebar shows the link.
- The `pr` skill still says `Part of #N`. If #1444 stays open after the merge, change the rule to `Closes #N` through `memory-keeper`. If it closes, reopen it, keep `Part of`, and check SH-675's state.
- Volley's `CONTRIBUTING.md:100` and `docs/process/planning/issue-writing.md:246` still say the number goes in the branch name only.

## In flight / uncommitted
- **Criteria limit hook.** `chore/criteria-limit` at `7e5a399` in volley-ai, worktree `/home/josh/gamedev/volley-worktrees/yarrow-criteria-limit`. Hazel was reviewing it when I wrote this. Once approved, land it on main, remove the worktree, and add to the `issues` skill that a hook enforces the limit of 4.
- **Bug bot, SH-805 (Overnight Bug Bot Go-Live).** Its first real run worked. It left a correct diagnosis on SH-713 (Old Ball Starts Off Court), whose fix must also change `tests/integration/test_starting_ball.gd`. The schedule and later stages are not built.
- **Leftover from the Haiku trial, which Josh ended.** The `Ledger:` exemption in `hooks/followup-cap.py`, its tests and `hooks/README.md` has no user now.
- **Graduation is owed.** The capacity hook showed room in cycles 21 and 22, and I have not refilled them.
- **Older worktrees, not from today:** `capture-1767`, `larkspur-1710`, `moss-souls`, `teasel-pysplit-old` and `zz-rally` in volley, and `bracken-prose` and `gru-voice` in volley-ai. `larkspur-1710` holds an untracked file and `zz-rally` holds edits, so look before removing them.
- One old stash in volley, `sh-744-levitation-cards`. `usage/usage.jsonl` in volley-ai is uncommitted, as at boot.

## Rules added today
Messages to Josh hold only the essentials and end with what is open for him, only when something is. PR titles stay within 50 characters and end with the issue number. An issue has at most 4 criteria, merged before split. One naming scheme covers every test. A sweep archives only issues in Completed projects, without asking.

SH-774 (Carnival) is due on 28 December and still in Ready.
