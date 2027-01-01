# Handoff 2027-01-01: time away and HUD

Read live at 00:48.

## Where the work is
The volley main tree is on `feature/1850-missed-balls-behind-sam`, clean and pushed at `3c8990e9`. It holds part two of SH-841 (Time Away Shows Sam's Misses). Part one merged as #1893.

Josh's rules for it: with autoplay, a ball in play when the game closed is in play on return, unless Sam missed it meanwhile. Without autoplay, balls rest next to Sam. "it depends if balls were in play when the game closed", then "if no autoplay balls don't need to stay in play".

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1894 (feat: show Sam's misses on return) | Balls back in play, missed ones behind Sam | Draft, CI green, no conflicts. Sorrel and Hollis approve. Aspen's review is not in | Take Hollis's fixes below, read Aspen, re-review the range, verify, approve, mark ready |

Hollis's fixes, none blocking, none made yet:
- `docs/court/bounds.md:25` and `:47` are wrong with the dog. Missed balls go to the feeder, or next to Sam without one.
- `post_session_rewards.gd:46`: the balls are not in the order Sam played them. Those already in play come before those served.
- `play_rate_recorder.gd:20`: "Without the dog" should be "Unless the dog refills the feeder".
- `court.gd`: rename `starting_ball_height`, which now places missed balls too. `saved_ball_loader.gd`: fix the "every saved ball" doc, and call the `missed` list `unplaced`.
- Tests: spread index 0 with a count of 6, `misses == 2` in the first prediction test, and the returning test's name should mention the ball.

Sorrel's note, which I would leave: closing just before a miss gets that ball served again.

## Waiting on Josh
- Nothing is blocking. He tries #1894 and merges it once it is ready.
- He has not reported playing Martha's taller racket (#1887), merged tonight. Rallies may run longer.

## Next up
1. Finish #1894. It is linked `closes`, so its merge completes SH-841.
2. Nothing else of ours is open in the current cycle. SH-827 and SH-824 are the artists'.
3. In Cycle 21, SH-814 (Shorter Skills) is the one High issue that is ours and not art. Medium: SH-825 (Bug Bot Reviews Its Fixes), and SH-816 (Feeder Loses Its Order), which waits on SH-688 (Ball State Owns Its Rules), which waits on SH-815 (Ball Placements, Low). SH-688 breaks saves, so I settle that with him first. He sets priorities as we go, so I read them again before I recommend.

## Check first
The bug bot's first nightly run is due today at 04:07 UK. None had run at 00:48. `gh run list --workflow bug-bot.yml`, event `schedule`.

## Done tonight
- SH-687 (Automatic Saving): #1885. The tab-close part was dropped.
- SH-820 (Court Responsibilities): #1886. The personal best lives in the saved records.
- SH-822 (Martha Plays Like Sam): #1887. Josh: it does not depend on the drawings. SH-784 (Martha Core Animations) stays as it was.
- SH-689 (Extract Inline UI Components): #1888 and #1890, with the theme preview at `scenes/dev/theme_preview.tscn`. Follow-up #1891 put every panel's look in the theme.
- SH-840 (Shortest Break That Pays): #1892. SH-678 (Clock Moved Back) was already built in #1813.
- The venue page was rewritten in #1889.

## In flight / uncommitted
- Aspen was reviewing #1894 when I wrote this. The report may be lost with the session, so I send a fresh `architecture` reviewer if it is.
- volley-ai: `handoffs/2026-12-27-bug-bot-proves-fixes.md` and `usage/usage.jsonl` were already modified before tonight. Left alone.
- `build/zz_data` in volley is a git-ignored leftover the delete hook refused. Josh has the command.
- No other worktrees and no stashes.
