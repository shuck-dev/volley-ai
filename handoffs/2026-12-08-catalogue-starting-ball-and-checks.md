# Handoff 2026-12-08 (late): catalogue, starting ball, and CI checks

## Where the work is
Josh's main tree is on `main` at `c3f7054a`, one commit behind origin (`4171d4dd`, #1460). It has one uncommitted change in `scenes/venue.tscn`: the editor's three normalisations, which #1464 commits. Once #1464 merges: `git restore scenes/venue.tscn && git pull`. No minion worktrees remain.

Merged today, all squash: #1451 catalogue (SH-661), #1452 starting old ball (SH-671), #1453 typed drop contract (SH-659), #1455 lefthook re-import on branch switch, #1460 PR size check (fails above 1000 added lines, deletions uncapped), #1461 British spelling for our own names, #1462 shell, Python, full-words and British spelling checks. The three tickets read Completed.

#1462 was squash-merged at 20:40 before its review fixes landed, so main has the version ci-and-workflows blocked: `check_british_spelling.py` rewrites a file passed by absolute path, quotations and titles in `docs/research` were respelt, and a heredoc regression hides shell arithmetic lines. #1463 carries every fix.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1463 | Follow-up to #1462: path safety and masking, restored quotations and titles, heredoc fix, -ise-only dictionary with `--check`, codespell pinned to 2.4.3, legacy names pruned to 22 | draft, ci-and-workflows approved, verified on `6e443a24`, bot APPROVE fired | Josh merges |
| #1464 | Editor re-save of `venue.tscn` (default `grow_horizontal` dropped, ext_resource in id order, CatalogueMenu `unique_id`) | draft, godot-scene approved, verified, bot APPROVE fired | Josh merges |

## Waiting on Josh
- Merge #1463 and #1464, both verified and bot-approved on their current heads. Run `lefthook install` if not yet done since #1455.
- Rename `DropSite` to `DropReceiver`? (#1453 merged, so a follow-up PR.)
- Rename `SaveManager.is_new_save` to `began_new_save`? (follow-up PR.)
- Save the drafted ticket "Ball State Owns Its Rules" (refactor, cycle 20, Low). The audit is at `scratchpads/audits/2026-12-08-save-state.md`. The plan and the ticket draft are at `scratchpads/plans/2026-12-08-ballmanager-break-up.md`; attach the plan to the ticket as a Linear document when it is saved.
- Tabs-only indentation for shell scripts (`check_asset_size.sh` uses spaces): add to the spacing checker? Unanswered.
- Playtest of the catalogue and starting ball on main. Josh playtests; I don't open game windows.
- Older, unanswered: Goblin spike questions (SH-660); the two stale memory rules from the 12-06 handoff.

## Next up
Cycle 19's next High is SH-662 Feeder, unblocked by the catalogue. It is visual work. Also queued: the BallState refactor (once ticketed), and a rename sweep for the 22 legacy GDScript names in `check_full_words.py` (`world_pos`, `btn`, `params` and others) so the allowlist empties.

## In flight / uncommitted
- `scenes/venue.tscn` in the main tree, committed by #1464.
- Five stashes, all from before today (newest 2026-11-30), untouched.

## Rules landed today (both banks)
Open Source Release tickets go in with no cycle. A verified PR's worktree comes down then. Godot UIDs use a–y and 0–8. Stale editor saves from another branch get restored; editor normalisations get committed in their own re-save PR. Test names are literal; integration tests follow player flows; normal, edge and exceptional is a ceiling. Plain British spelling with -ise.
