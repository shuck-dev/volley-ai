# Handoff 2026-12-27: the bug bot proves fixes

## Where the work is
- Main thread: SH-805 (Overnight Bug Bot Go-Live), GitHub issue #1723. #1807 (ci: have the bug bot write and prove a fix #1723) merged today, so the bot on main diagnoses a bug, writes a fix and proves it in a container.
- The main tree is on `ci/1723-bug-bot-open-pr`, pushed at `c958bc23`, five commits over `d7d97cfd`, with no PR yet. Main has moved on since, so merge it in before opening one.
- On that branch: "replay" renamed "prove", files left out of a patch listed in the summary, the run stopped at the start while five open PRs carry the `bug` label, and the proof test split below. All 321 script tests pass. **No bot run has tried the branch.**

**Proof and lasting tests.** The bot shows the bug in `tests/integration/test_zz_bug_proof.gd`, which must never reach a PR. The tests the fix leaves behind are separate, because a unit test of a new function cannot load without the fix. Josh called my test of a rare moment "a fringe test case", then said "unit tests count too".

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1812 (feat: show what was earned while away #1445) | "+1240 soul while you were away" as the game opens | Tag moved to the screen's bottom edge at Josh's ask. Approval sent on `188de10c`, checks green | Confirm the approval shows. Its merge completes SH-676 (Rewards on Return) |
| #1811 (fix: start the volley counter when bought #1558) | The counter counts for itself | Approved on its head, checks green | Merge completes SH-718 (Volley Counter Counts Unbought) |
| #1806 (chore(deps): Bump ruff from 0.17.7 to 0.17.8) | Dependabot | Not reviewed | Its one reviewer |

My merge watches end with this session. Restart `scripts/pr/watch-merge.sh` for #1811 and #1812.

## Waiting on Josh
- Merge #1811 and #1812.
- May I remove "Where the player owns the feeder, the tag shows how many loaded balls are left." from SH-676? He said "feeder text is not needed", and #1812 leaves it out.
- SH-713 (Old Ball Starts Off Court) keeps its bot document: he said no to deleting it, so the bot skips that bug. Fixing it by hand is open.

## Next up
1. Bug bot: the step that opens a draft PR. A separate job holds `BUG_BOT_APP_ID` and `BUG_BOT_APP_PRIVATE_KEY`, both already in the repo. It applies the proven patch without the proof test, never runs the bot's code, pushes `bug/<n>-<slug>` and opens a draft, on real runs only. New test scripts need their `.uid` files. I have not checked what the App may do.
2. Before that PR goes up, one dry run of the branch on a bug with no bot document. SH-718 works until #1811 merges.
3. Move `BUG_BOT_VOLLEY_AI_REF` to a newer reviewed commit. It is pinned at `a49a9ac2`, from before today's test rules.
4. Then the independent review stage, and the schedule with its token cap and retry limit. The plan document on SH-805 is out of date.
5. Next game feature: SH-678 (Clock Moved Back), the last open Post-Session Loop issue in this cycle. A clock moved back now pays nothing and resets the saved time. Its document predates the measured rate, and so does "Court on Return: build detail" on SH-676.

SH-820 (Court Responsibilities) names a session recorder that #1805 (feat: pay a measured rate between sessions #1444) removed. SH-774 (Carnival) is due 28 December and still Ready.

## Findings to keep
- Each dry run that wrote a fix cost an estimated $0.71 to $1.13. The first fix for SH-718 called a function #1805 removed; the second carried a variable it did not need and weakened the rally test. "Proven" says only that the proof and the fix agree.
- Model-written code on a runner could write the Actions cache the release jobs load, so the proof runs in a container with no network.
- A file moved in Godot needs `godot --headless --path . --import` before the tests mean anything.
- The capture tool films about 15 frames a second and starts after the scene settles, so a short tween is over or a blur. For the return tag I set `Engine.time_scale` to 0.2 in a throwaway edit, popped the tag from the scenario, and re-timed the GIF.
- This shell's `ANTHROPIC_API_KEY` has no credit, so a local `claude -p` fails.

## In flight / uncommitted
- No minions running.
- Today's volley-ai rules, all reviewed: issue titles, follow-up and approval summaries, 800 characters for a PR description with a hook, what closes a GitHub issue, and unit tests for fringe bugs. The skill names `VolleyCounter.next_shown`; the function is now `next_shown_count`.
- Left from the last handoff and not looked at: filing the feeder dial issue, acting on small choices without an answer, the test of `dialogExpiry`, and graduation into cycles 21 and 22.
- Older worktrees: `capture-1767`, `larkspur-1710`, `moss-souls`, `teasel-pysplit-old`, `zz-rally`. One old stash, `sh-744-levitation-cards`. Not mine and uncommitted: `usage/usage.jsonl` in volley-ai, `.gitignore` and `README.md` in the working copy.
