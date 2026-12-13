# Handoff 2026-12-09: interface bar and scoreboard

## Where the work is
The main tree is on `feature/1433-scoreboard` at `5cd4ee83`, clean and level with origin. It is #1471, the second PR on SH-670 (linked `closes`). #1467 (the wooden bar, `3e1c3c17`) and #1469 (ball art recentred, 256 import with mipmaps, `0522c38a`) are on main.

#1471 as it stands: the bar's scoreboard holds only the volley count, on 2 pixel-art seven-segment digits (13x23 glyphs, 3px segments, one-pixel diagonal gaps, built from per-segment pixel runs, spec in `scratchpads/research/2026-12-09-pixel-seven-segment.md`). The best shows as a cream paper tab on hover of the count and once per rally on a new best; autoplay as a tab on a real switch. Grooves removed. CI green on `5cd4ee83`.

**Josh changed direction at the end of the session:** drop the bar, float the elements, and put the volley counter back in the world (diegetic). #1471 is on hold for that. I proposed reworking #1471 in place rather than a new PR, and asked four questions, all unanswered:
1. Do the floating kit wells and planks get a small backing of their own, or float bare?
2. Where does the scoreboard stand in the venue (back wall, a post by the court, hung above)?
3. Pixel scale in world space: the digits stay crisp only at whole-number camera zoom. Draw at the base scale and accept softness when zoomed, or keep the board on its own screen-space layer?
4. Where do the best and autoplay tags rise from: the scoreboard object, above it, or elsewhere?

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1471 | Scoreboard, pixel digits, bar tags (SH-670) | draft, battled, CI green on `5cd4ee83`, last bot APPROVE was on `7088ae02` (before the pixel digits) | Rework for floating elements and a diegetic counter once Josh answers; re-battle; re-approve |
| #1472 | Layout probe, outline overlay, capture tool with `--query` and `--compare` (dev only, `scripts/dev`) | draft, code-quality blocked on a real-save wipe, fixed in `b51f6442` (in-memory save storage); 990 of 1000 lines; CI watch was running when written | Confirm CI, a quick re-review of the fix, then bot approve. Josh merges |
| #1470 | Docs for the bar | draft, fixes in, CI green on `53c7dcd9`, no bot verdict | Now points the wrong way: it rewrote the bible for bar readouts. Rework after the redesign settles, keeping the bible's diegetic counter |

## Waiting on Josh
- The four redesign questions above.
- SH-670's criteria say the readouts "read from the bar"; they need his rewording for floating elements and a diegetic counter.
- Save the drafted "Scoreboard Digits Upgrade" ticket (board starts at 2 digits, 3 levels to 5, overflow shows all 9s, blocked by SH-670, cycle 20). Draft lives in the conversation only; re-draft from this line if needed.
- Ticket for the full-words check to look at declared names only? Offered, unanswered.

## Next up
The redesign on #1471 once answered. Then SH-689 (extract inline UI components, cycle 20): with floating elements each one becomes its own scene; its survey and the saved theme preview (`scratchpads/plans/2026-12-09-theme_preview.tscn`) still apply.

## In flight / uncommitted
- No minions running.
- Worktrees: `volley-worktrees/interface-bar-docs` (#1470) and `volley-worktrees/layout-capture-tools` (#1472), both kept until their PRs are verified.
- The capture minion noticed the `full_bar` scenario draws the second kit slot empty though two balls are added; likely its staging, unchecked.
- Stashes: three old ones, untouched.

## Ways of working set today (all in memory)
Game captures run on Xvfb (`xvfb-run ... --display-driver x11 --rendering-driver opengl3`, scratch XDG_DATA_HOME), never on Josh's screen; once #1472 lands, use `scripts/dev/capture/capture.sh` with `--query` to measure alignment before showing him anything. Every terminal command but a quick read runs in the background, and every push gets a background CI watch gated on that commit's runs. Tests never rely on art. The game uses PNGs only; `.tmp.svg` sources use the skip importer. At small sizes UI is pixel art: whole pixels, no anti-aliasing, integer thicknesses.
