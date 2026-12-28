# Handoff 2026-12-28: health reviews

## Where the work is
The volley main tree is on `main`, clean, at `5359c0ac`. Health reviews are back in a simple form: rules in `docs/process/planning/project-management.md`, writing style in `voice-technical` (Health updates), and the `/health` skill, which asks Josh first and posts only after his yes. All three were reviewed and approved.

Capacity and trade-offs live in the private `/home/josh/gamedev/office/health-notes.md`. volley and volley-ai are public, so nothing from that file goes in them.

The first round is due when the cycle Nigel ends on 2027-01-05. Projects and the initiative both get an update every cycle.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1834 (docs: change the health update example) | Swaps the sample update for a simpler one | Ready, approved, checks green | Josh merges |

Merged today: #1821, #1824, #1825, #1826, #1828, #1829 and #1832 (docs: add projection and health updates).

## Linear today
- Itch Demo: the projection line is in its description and its target date moved. Create Martha's target moved too. The other project dates stay, at Josh's word.
- SH-827 (Garden Edge Touch-Ups) filed in Nigel, assigned to the garden's artist, with no priority yet.
- SH-678 (Clock Moved Back) lost its goblin criterion and its Goblin Spike blocker, so nothing blocks it.
- SH-693 (Sam Hover Gestures) moved from Create Pluck to Create Diegetic Signage.
- Also filed: SH-822 (Martha Plays with Sam's Reach), SH-824 (Sam and Martha Proportions), SH-825 (Bug Bot Reviews Its Fixes), SH-826 (Bug Bot Runs Overnight).

## Waiting on Josh
- Merge #1834.
- SH-817 (Smaller Character Art): move it from Cycle 22 to 21, have it block SH-784 (Martha Core Animations), and change the frame size to about 574 × 728? Without it, Martha's animations would take the game over its sprite memory budget, by estimate. Cycle 21 is full for issues with no project, so it needs a project first.
- SH-784 (Martha Core Animations) should block SH-822 (Martha Plays with Sam's Reach), which needs its crouch and swing frames. They are only related today. I raised it and have no answer.
- SH-821 (Bug Bot Keys on Main Only): start it? Josh has to add the App private key to the new GitHub environment.
- `issue-writing.md`: replace the "We need a 2D sprite sheet." example in a small docs PR?
- Itch Demo's description still says "treated as a first pass rather than a final one", which disagrees with the polish allowance. Cut it?
- SH-660 (Goblin Spike) asks only about a clock moved forward. Reword it to "moved the clock"?
- What gives first if polish runs over: an unstarted project, or the date?

## Next up
Read #1834's state. Then the open issues in Nigel with no assignee, highest priority first: SH-774 (Carnival, Urgent) and SH-800 (Ball Structure, High) have no project. SH-694 (Pluck Glove Cursor, Medium) and SH-790 (Automation Sounds, Low) belong to projects, which the boot rule puts first. When one starts, name it to Josh, move it to Dispatched and assign it to him.

## In flight / uncommitted
- No minions are running. A `watch-merge.sh` on #1834 runs in this session and ends with it.
- volley-ai: `handoffs/2026-12-27-bug-bot-proves-fixes.md` and `usage/usage.jsonl` were already modified, not by this thread. The memory working copy has the same for `.gitignore` and `README.md`. All four left alone.
- Older worktrees, not from this session: `bug-bot-review`, `capture-1767`, `moss-souls` and `teasel-pysplit-old` are clean. `larkspur-1710` has 1 uncommitted file and `zz-rally` has 2. I did not open them.
- One old stash: `sh-744-levitation-cards`.
