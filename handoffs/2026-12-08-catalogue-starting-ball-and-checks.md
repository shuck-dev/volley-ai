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
- Save the drafted ticket "Ball State Owns Its Rules" (refactor, cycle 20, Low). The audit, the plan and the ticket draft are in the appendix below; attach the plan to the ticket as a Linear document when it is saved.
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

## Appendix: save-state audit and BallManager break-up plan

Two read-only minion reports from 2026-12-08, kept so the BallState refactor ticket can be filed and worked from them. Both read origin/main as of `90df6a41` (the starting-ball and catalogue PRs had not merged into the planner's view in full).

### Save-state audit (Malachite)

**Verdict:** ownership is centralised, access is distributed. Every piece of persisted game state lives in a SaveSlice owned by SaveManager. `Settings` keeps a separate `user://settings.cfg` for preferences by design. Statics (`GameRules`, `BallKey`'s regexes, debug flags) hold no player state. Only `EconomyState` is a real object: its `earn`, `refund` and `spend` live on the slice and the manager forwards. The other slices are public-field bags with their rules in managers.

Findings, most spread first:
1. **BallState is a bag; BallManager holds the logic.** `ball_manager.gd` edits `_state.ball_*` directly at lines 46-47, 61-63, 74, 123, 134-135, 150, 193-202, 226-229, 244-253, 279-293, 300. The placement invariant (clear slot and venue position on each move) is at 244-253. `give_back` clears the four dictionaries by hand at 226-229.
2. **PartnersState is a bag.** `progression_manager.gd` appends to its arrays at 98-99 and 134 and does its own membership checks at 31, 34, 76, 127, 130. `court.gd:84` and `:119` read `active_partner` directly.
3. **UnlocksState and RecordsState are written from outside.** `progression_manager.gd:43, 61, 117` set `shop_unlocked = true`. `court.gd:96-97` compares and writes `personal_volley_best`.
4. **UpgradesState.** `upgrade_manager.gd:24` and `:62` read and write `levels[...]` directly.
5. **Manual saves.** About 10 call sites must remember `SaveManager.save()` (`ball_manager.gd:205, 234, 305`, `ball_kit.gd:115`, `upgrade_manager.gd:67`, several in `progression_manager.gd`). Fix direction: slices emit `changed` and SaveManager debounces.
6. **Duplication.** `_to_typed_*` helpers repeat in `ball_state.gd` and `partners_state.gd`. `upgrades_state.gd:25-33` hand-rolls its parsing. SaveManager lists each slice in four places (`_SLICE_SCRIPTS`, the field, `_ensure_slices`, `_slices`).

Fix shape: each slice owns its invariants and exposes intent methods (`own`, `place`, `recruit`, `unlock_shop`, `record_volley`); fields go private; managers keep domain rules and signals. Order: BallState, then PartnersState, then the small ones. CatalogueState already follows the shape (fixed on #1451 before merge).

### BallManager break-up plan (refactor planner)

**Survey.** Outside BallManager and BallState, no production script touches BallState's four dictionaries; only tests do (`test_ball_state`, `test_progression_data`, `test_saving`, and the helper that swaps `BallManager._state` and `.items`). `items` is read in 9 places (`progression_manager`, `shop_shelf`, `ball_name_overlay`, `dev_item_panel` ×2, `dev_shop_panel` ×3). `get_item`: `ball_tracker`, `item_drag_controller`. Signals: `item_level_changed` (paddle, two dev panels), `item_placement_changed` (paddle), `state_changed` (ball_kit). No `.tscn`/`.tres` references BallManager. `get_default_ball_launch_velocity` has one caller, `item_drag_controller` (three sites), and reads only `GameRules.base.ball_speed_min`.

**Target shape.**
- **BallState** owns the rules, no signals: `own(key)`, `release(key)`, `place_loose(key, position)`, `place_stored`, `place_on_court`, `place_in_kit(key, slot)`, `level_of`, `placement_of`, `owned_count_of(base)`, `keys_at(placement)`, `kit_occupant(slot)`, `venue_position_of`, `mint_key(base, reserved)`. Mutators return the previous placement or a changed flag so the manager can emit.
- **Ball registry**, a plain RefCounted or static class, not an autoload (load order and the web-export parse cycle): the item list, `find(key)`, base-key resolution. Not the catalogue: that sells court items.
- **Launch velocity** moves onto the rules resource as `default_launch_velocity()`.
- **BallManager keeps** the three signals, the save calls, the autoload seam, and thin forwards for `take`, `give_back`, `activate`, the kit and loose-in-venue calls: about 12 public methods (it sits at gdlint's 20 today).
- `ball_tracker`'s temporary-key use of `generate_instance_key(..., reserved)` could call `BallKey.generate` directly.

**PRs, each leaving the game working and the save format unchanged** (`to_save_dict` keys stay):
1. Launch velocity to the rules resource: 3 files, drag-launch path only.
2. BallState intent methods with unit tests; BallManager delegates internally, public API and dictionaries unchanged.
3. Close the fields: tests and helper onto intent methods, dictionaries underscored. Risk: typed `Dictionary[String, int]` assignment in `apply_save_dict`; covered by the round-trip tests and `test_saving`.
4. Registry extraction: ~14 call sites plus `ball_test_helpers` and `test_dragging`; keep `BallManager.items` and `get_item` as forwarders for one PR.
5. Prune: drop the forwarders, merge `get_placement` and `_get_placement`, update `TESTING.md` and `docs/kit/INDEX.md`.

Keep `take` and `activate` stable through steps 2 and 3: `ProgressionManager.grant_starting_balls` (#1452) calls them. Later notes: `_register_existing_items` calls `SaveManager.save()` inside its loop; check `state_changed` fires for the kit after `save_cleared`; `docs/spikes/2026-05-19-ball-state-ownership.md` may hold prior design.

### Drafted ticket (not saved; waiting on Josh)

**Ball State Owns Its Rules**, label refactor, cycle 20, Low.

> As the team building Volley!,
> I want ball ownership and placement rules kept on the ball save slice.
> So that saved state has one owner and the ball manager stays small.
>
> **Acceptance criteria**
>
> * Only the ball save slice changes ball ownership, levels and placement.
> * Code finds ball definitions through one registry.
> * The default launch velocity lives with the game rules.
> * The ball manager forwards to the slice and raises its signals.
> * Existing saves load unchanged.
