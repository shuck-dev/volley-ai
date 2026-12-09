# Handoff 2026-12-09: interface bar and scoreboard

## Where the work is
The main tree is on `feature/1433-scoreboard` at `7088ae02`, clean and level with origin. It is #1471, the second PR on SH-670 (linked `closes`). #1467 (the wooden bar, `3e1c3c17`) and #1469 (ball art recentred, 256 import with mipmaps, `0522c38a`) merged to main today.

The scoreboard now holds only the volley count: red seven-segment digits, two of them, on a dark framed board. The best shows as a cream paper tab on hover of the count and once per rally on a new best. Autoplay shows only as a tab on a real switch. The grooves are gone. Josh's latest call: at 14x24 the digits are pixel art and still look non-standard. A researcher is out on how seven-segment digits are drawn as pixel art; the redraw waits on its spec and Josh's look at it.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1471 | Scoreboard and bar tags (SH-670) | draft, battled and re-battled, CI green on `7088ae02`, bot APPROVE fired on that head | Redraw the digits as pixel art once the spec is agreed, re-verify, re-approve. Josh merges |
| #1470 | Docs for the bar (bible, tech context, venue, kit, shop, art pipeline) | draft, docs-and-writing fixes in, CI green on `53c7dcd9`, no bot verdict yet | Josh's call on the bible lines, then bot review. Note it still describes the readouts as count plus best; the scoreboard redesign changes that |

## Waiting on Josh
- Merge #1471, after the pixel-art digits.
- Bible: take the count out of the camera-constants list and name the bar readouts as the deliberate HUD exception in section 13? Unanswered.
- Save the drafted ticket "Scoreboard Digits Upgrade" (board starts at 2 digits, 3 levels up to 5, overflow shows all 9s, blocked by SH-670, cycle 20). Draft is in the conversation only: re-draft from that description if needed.
- Ticket for the full-words check to look only at declared names, not engine calls? Offered, not answered.
- Optional: unit test for `SegmentDisplay.segments_for`.

## Next up
1. Read `scratchpads/research/2026-12-09-pixel-seven-segment.md` when the researcher lands it, bring Josh the pixel spec, then redraw `scripts/hud/segment_display.gd` as pixel art (integer coordinates, no anti-aliasing, likely per-segment pixel masks).
2. SH-689 (extract inline UI components, cycle 20) once SH-670 closes; its brief carries the survey (bar, upgrade menu HoverCard and Header, shop Poster and TableFront, dev HUD panels) and the theme preview saved at `scratchpads/plans/2026-12-09-theme_preview.tscn`.

## In flight / uncommitted
- Researcher: pixel seven-segment digits, writing to `scratchpads/research/2026-12-09-pixel-seven-segment.md`.
- gdscript-implementer: layout probe, outline overlay, capture tool, plus a component query (`--query <selector>`), in worktree `volley-worktrees/layout-capture-tools` on `chore/layout-capture-tools` (still at main's `3e1c3c17` when read, so nothing committed yet). It pushes and reports; I open the draft PR and give it one reviewer.
- Worktree `volley-worktrees/interface-bar-docs` (#1470) stays until that PR is verified.
- Stashes: three old ones (newest from `feature/1278-player-upgrades`), untouched.

## Ways of working set today (all in memory)
Game captures run on Xvfb (`xvfb-run ... --display-driver x11 --rendering-driver opengl3`, scratch XDG_DATA_HOME), never on Josh's screen. Every network or API command runs in the background, and every push gets a background CI watch gated on that commit's runs. Tests never rely on art; the missing-art tracker and leak gate forgive a theme that fails only because its PNGs are LFS pointers. The game uses PNGs only; `.tmp.svg` sources use the skip importer. Josh turned off save-on-focus-loss and save-before-running in the editor.
