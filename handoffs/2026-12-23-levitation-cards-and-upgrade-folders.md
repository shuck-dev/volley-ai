# Handoff 2026-12-23: more Ball Levitation cards, and the upgrade folder split

## Where the work is
- Main tree `/home/josh/gamedev/volley` is on `feature/1600-more-ball-levitation-nodes` at `dc392905`, clean, 1 behind origin/main. No commits on it yet.
- Main thread: SH-744 "More Ball Levitation Nodes" (GitHub #1600), Dispatched, in cycle Nigel. Two continuation cards, `ball_levitation_2` and `ball_levitation_3`, each 3 levels of +1 ball with `continues_upgrade = ball_levitation`. All three maxed gives 1 + 9 = 10 balls through the existing `get_bonus` line sum. No new logic, so no new test. GUT was 313/313 with them.
- The cards are blocked on #1771: `resources/upgrades` went over the 10-file folder limit, so the split went out as its own sweep PR.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1771 (refactor: group the upgrade cards into folders by board line) | 25 cards into soul_economy/automation/scoreboard/kit/sam | ready, bot-approved, CI green; godot-scene and verifier pairs all passed | Josh merges; watch-merge was running |
| #1766 (refactor: give the shop config one owner) | shop owns the one config and hands it down | ready, bot-approved at `c52cbea8`, CI green; code-quality approved, verifier pair passed | Josh merges; watch-merge was running |
| #1767 (refactor: declare each capture scenario in one place) | capture scenarios as data | ready | Josh merges |
| #1765 (chore: remove dead code) | dead code | ready | Josh merges |

## Waiting on Josh
- Merges: #1771, #1766, #1767, #1765.
- SH-744 prices, my placeholder: card 2 costs 22,500, 27,500 and 32,500; card 3 costs 40,000, 50,000 and 65,000. Card 3's top level is above the board's current top of 40,000.
- Still open from 2026-12-22: does #1770's autoplay button read clearly as "on"?
- SH-736 "Ball Slot Shows": still blocked on the brown-plinth question.

## Next up
Once #1771 merges: switch to main and fast-forward, recut `feature/1600-more-ball-levitation-nodes` off origin/main, and `git stash apply` the `sh-744-levitation-cards` stash (by SHA). Move the two cards into `resources/upgrades/sam/`, then fix their `_DEFINITION_PATHS` entries and the two `ext_resource` paths in `upgrade_menu.tscn`. Their uids are `uid://bcnrd61veow8e` and `uid://bwg7uikhrfbp3`, node unique_ids 428020999 and 1002916763. Then commit, open the draft PR, link it `closes` to SH-744, capture the board for the artifact (UI change), and battle it. The diff touches a .tscn, .tres and .gd and changes `resources/upgrades/**`, so save-format-warden is in the lanes.

## In flight / uncommitted
- `stash@{0}` "sh-744-levitation-cards": the two new .tres files plus the manager and menu-scene edits, written for the old flat paths.
- Worktrees: `moss-souls` (#1761 has merged, so it can go), `larkspur-1710` (bug bot preflight, untracked `zz-msg.txt`), `teasel-pysplit-old` (stale, detached).
- Memory-keeper was appending today's A/B ledger rows (#1771 godot-scene, #1766 and #1771 verifiers) when I wrote this. I didn't confirm it landed: check `usage/review-model-ab.md` for 2026-12-23 rows.
- Landed today: memory node `project_capture_grows_into_prod_playtest` (golden `ed62dad`).
- The Haiku verifier on #1766 wrote and then removed a temp file inside the main tree's `.git/`, against its read-only brief. I logged it in the ledger brief as a process slip to watch.
