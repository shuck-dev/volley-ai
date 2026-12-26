# Handoff 2026-12-26: measured play rate

## Where the work is
- SH-675 (Post-Session Rewards), GitHub issue #1444, still open on GitHub and Challenged in Linear.
- #1805 (feat: pay a measured rate between sessions #1444) is approved on its head `64296e6c`, ready, green and mergeable. It is linked as `closes`, so its merge completes SH-675. Its branch is in the main tree, `/home/josh/gamedev/volley`.
- It replaces the simulation that #1802 (feat: play rallies out between sessions #1444) merged earlier today. Josh closed #1804 (feat: serve from the feeder between sessions #1444) unmerged.

**The rule as built.** The rate is all soul earned per second of open game time, by hand or under autoplay, fading by half every 10 minutes. An Autoplay owner is paid that rate for up to 10 minutes, plus 10 for each ball loaded in the feeder, or the whole time with the feeder and the dog. One loaded ball is used per 10 minutes started after the first 10. Autoplay switches on when the game opens. The reasons are in the spike `docs/spikes/2026-12-26-measured-play-rate.md` on that branch.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1805 (feat: pay a measured rate between sessions #1444) | Time away pays a measured rate | Approved, ready | On merge, check SH-675 moved to Completed and #1444 stayed open |

## Waiting on Josh
- Merge #1805.
- Update SH-675's criteria, which still describe the simulation. I proposed: "Between sessions, the player earns soul at the rate they lately earned it live." / "Autoplay is paid for up to 10 minutes, each ball loaded in the feeder adds 10, and the feeder with the dog covers the whole time." / "When a session starts, soul earned joins the balance and the feeder holds its unserved balls." / "Without the Autoplay upgrade, the player earns nothing between sessions."
- File the feeder dial as its own issue. He said "y own issue" before he saw the draft, and has not answered on the draft itself. Cycle 21, feature, no project or priority:

> **Feeder Balls in Play Dial**
> As a player,
> I want to set how many balls the feeder keeps in play.
> So that buying Ball Levitation doesn't fill the court with more balls than Sam can keep up.
> - The feeder has a second dial, which sets how many balls it keeps in play, from one up to Sam's levitation limit.
> - While that many balls are in play, the feeder holds its next serve.
> - Each Ball Levitation level opens one more notch.
> - After a reload, the dial keeps its setting.

- Whether I should go ahead on easily undone choices when he does not answer a text question. I offered the rule, and he has not answered.
- `dialogExpiry` is now `"60s"` in `~/.claude/settings.json`, backup beside it as `settings.json.before-dialog-expiry`. By its description it cancels a permission prompt sent over Remote Control after 60 seconds. My one test ran the command, so it proved nothing. It needs a new session with Remote Control connected and a prompt left alone.

## Next up
1. After #1805 merges, SH-676 (Court on Return), then SH-681 (Return Tag). Both are the next Post-Session Loop issues in this cycle, and their text and build details predate the measured rate. SH-681 still speaks of a pool. Read them against the new spike before starting.
2. SH-678 (Clock Moved Back), also in the cycle. Today a clock moved back pays nothing and resets the saved time.
3. SH-820 (Court Responsibilities), filed today. Its first criterion names the session recorder as a reader of the volley count. #1805 removes that recorder and `Court.volley_count()`, so the criterion needs rewording.

The Linear document "Measured Rate: plan" on SH-675 is out of date: it still pays by ball life. "Automation Plays On: build detail" describes the simulation. The spike is the current text.

## Findings to keep
- One standard ball under autoplay went 20 game minutes with no miss and earned about 46 soul a minute in a separate ten-minute run. Three balls topped up after each miss earned 8, five earned 3. Single runs, no partner, no Sam upgrades. SH-737 (Ball Collisions Release Soul), in the Vault, is the nearest existing fix.
- A direct GUT call without `--fixed-fps` runs in real time and fails shop and touch tests at random. `./.ci/gut.sh` passes it.

## In flight / uncommitted
- No minions running. The merge watch on #1805 ends with this session, so restart `scripts/pr/watch-merge.sh 1805`.
- Landed today in volley-ai: the criteria limit hook, `Closes #N` as a PR body's last line, no "open for you" line when nothing is open. In the working copy only, a leaner boot.
- Volley's `CONTRIBUTING.md:100` and `docs/process/planning/issue-writing.md:246` still say the issue number goes in the branch name only.
- The current cycle was rescoped to 20 with six issues moved in, then SH-677 (Miss Rates From Play) was retired and archived.
- Still owed from the last handoff: graduation into cycles 21 and 22, the unused `Ledger:` exemption in `hooks/followup-cap.py`, and SH-805 (Overnight Bug Bot Go-Live)'s schedule. SH-713 (Old Ball Starts Off Court) has a diagnosis and is in this cycle.
- Older worktrees: `capture-1767`, `larkspur-1710`, `moss-souls`, `teasel-pysplit-old` and `zz-rally` in volley, `bracken-prose` and `gru-voice` in volley-ai. `larkspur-1710` holds an untracked file and `zz-rally` holds edits, so look before removing them.
- One old stash in volley, `sh-744-levitation-cards`. Uncommitted and not mine: `usage/usage.jsonl` in volley-ai, `.gitignore` and `README.md` in the working copy.

SH-774 (Carnival) is due on 28 December and still in Ready.
