---
name: test
description: GUT test discipline for Volley. Read before writing the first test or touching test code. Covers what tests to write, efficiency patterns, and hard churn limits.
---

# Test discipline

Three concerns: what earns a test, how to keep it fast, and when to stop.

## What earns a test

Write the fewest cases that each prove a distinct behaviour the live game reaches. Every case earns its place by catching a real failure; if it does not, it does not exist.

A case earns its place only if:
- It proves a **behaviour the game actually reaches** (a live caller drives the path).
- It asserts on **observable outcomes** (public state, emitted signals), never private fields.
- It would **fail if the production logic were wrong**.

**Pure logic ships with its tests.** A static or `RefCounted` function with no node and no autoload gets, per piece of logic, usually a normal, an edge, and an exceptional case, written with the change. The three cases are a ceiling, not a quota. I write the cases the logic has: where it has no real edge or exceptional input, its tests stop at the cases it has. A test that restates half of another case is cut. (`feedback_only_write_tests_when_asked`). Anything else gets a test only when Josh asks.

**Integration tests cover critical paths only** (a general player flow: a rally, a drag, a purchase), driven through real input, so their count stays small. Before I write one, in a bug fix as much as in a feature, I name the critical path it covers. A feature's edge cases, such as a throw onto the court from beside it, go in pure-logic unit tests when the logic lifts out, or ride on the critical path. Josh, 2026-12-16, after PR #1641 kept a flick-from-beside-the-court test in a bug fix: "we test critical path in integration tests, the flick is not that" (`feedback_test_logic_not_scenes`).

**A node test is the rare exception, written only when the behaviour needs a node.** A test under `tests/node/` (a node, autoload or scene-backed test) couples to the implementation and makes the code harder to change. Pure logic gets unit tests. A critical path gets an integration test. I write a node test only when the behaviour cannot be reached as pure logic and exists only once nodes interact, such as a split goop merging through a physics contact. Logic tangled with a node gets lifted into a pure function first. A missing node test is never a review finding. Josh, 2026-12-15, on PR #1632, which added two node test files and widened a third: "node tests should only be used when really needed we dont want to make impl harder" (`feedback_test_logic_not_scenes`).

**An integration test drives a flow a player triggers.** I name the player action that starts it before I write the test. Wiring only a developer reaches (a dev-only save clear, driven by emitting `save_cleared` by hand) is not a player flow: pure logic it calls in game code gets unit tests, and the rest stays untested. A reviewer finding that wiring is untested gets weighed against these rules before any test is added (`feedback_test_logic_not_scenes`). I write no test for an action with no effect, integration or unit. A test checks the effect of an action: a ball lands on the court, soul is spent, an upgrade unlocks. Josh, 2026-12-12, of a test dropping a bought ball back on the shop: "not a flow we expect to do anything", then "actually these paths dont need tests". One integration test makes several checks along its one flow, rather than splitting into one claim per test (`feedback_test_names_flat_condition_outcome`).

**An integration test asserts its one flow's effect.** I leave out a negative cross-system check, a claim that one system leaves an unrelated system alone. The two systems are loosely coupled. Such a check proves little. Where an acceptance criterion says one input leaves another system untouched, the evidence is the code path, such as the press area yielding to a pickable ball grab. Josh, 2026-12-21, on PR #1759: "the coriation between ball and sam is weak delete". `test_finger_drag_ball_off_sam` asserted Sam's height held while a touch drag moved a ball off him, and that assertion passed with Sam's give-way removed (`feedback_test_logic_not_scenes`).

**An integration test covers the flow it names, and stops there.** A step that is not part of the player's action gets its own test, and a name joining two actions with "and" is the sign to check. `test_buy_ball_and_drop_it_on_court` and `test_tap_opens_and_closes_shop` pass that check, because their steps belong to one flow. Closing the board is not part of buying an upgrade, so `test_tap_buys_upgrade_and_closes_board` became `test_tap_buys_upgrade` and `test_tap_opens_and_closes_upgrade_board`. Josh, 2026-12-23, on PR #1774: "this flow is wrong, closing it not a part of buying an upgrade" (`feedback_test_logic_not_scenes`).

**Tests never rely on assets.** CI checks out without Git LFS, so art there is pointer files. When a test fails only because its art is missing, I fix the test harness: `tests/hooks/missing_art_tracker.gd` and the Leak gate in `.github/workflows/test.yml` and `.ci/run_gut.sh`. CI stays without LFS, and every scene stays under test (`feedback_test_logic_not_scenes`). Game code a test reaches draws without art. I draw its shapes procedurally, or guard the draw call on a loaded texture, because a draw from pointer art errors in CI and fails Tests (volley #1638).

Cut on sight:
- Wiring / plumbing (connection tests break on every reroute). Test logic directly (construct
  the object, call the method); do not build a scene subtree to prove behaviour a direct call
  would prove faster and without the fixture drifting from production (`feedback_test_logic_not_scenes`).
- Hollow tells: subject prop never read, guard reachable only by impossible direct call, re-asserting an engine guarantee.
- Coverage-chasing: a case exists to catch a failure, never to move a number.
- Near-duplicate cases: one rule over many inputs is one parameterized table (below), not N functions.

Name each case by what it tests, literally, in plain words with no figure of speech (`test_item_cannot_be_bought_when_soul_is_too_little`, not `test_an_item_out_of_reach_cannot_be_bought`). The name reads as a plain sentence to someone who has not opened the code. It uses the code's names for things (the drop point, the stack) and says a state in plain words (resting) rather than spelling out its constant: `test_ball_is_on_stack_when_resting_near_drop_point`, not `test_ball_is_on_stack_when_out_rest_in_its_column`. A quantity in a name or a test comment is its number with its unit, never a figure of speech or a vague measure: `test_autoplay_reaches_low_ball_when_paddle_rests_0_4_pixels_below_floor_bound`, not `..._a_hair_below_the_floor_bound`, and "grounded 1.1 px past the floor bound", not "just past the tolerance". Josh, 2026-12-21, on PR #1737: "a hair is not specific". Every test name, unit, node and integration alike, drops articles and other connecting words that carry no meaning ("the", "a", "an", "its"): `test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more`, not `test_the_dog_takes_all_the_balls_it_can_carry_when_the_feeder_has_room_for_more`. Josh, 2026-12-13: "for tests contecting words can be killed like the a". `test_feeder_serves_its_loaded_ball_into_play` became `test_feeder_serves_loaded_ball_into_play` (Josh: "yeah drop"). Each word keeps its plain grammatical role, so a verb is never turned into a noun: "its carry" became "all balls it can carry" ("carry is not really a noun here"). A unit test and an integration test take different shapes. Josh, 2026-12-12: "integration tests are different so dont exactly follow the unit test rules, they are all about the player and the flow in general".

An integration test names the player's flow, starting at the action: `test_buy_ball_and_drop_it_on_court`, `test_buy_two_balls_and_drop_both_on_court`, `test_let_go_before_paying_and_get_soul_back`. The player is implied ("player in name is redundant"). Articles drop ("for stuff like this a can drop"). The name states no expectation and no `when` condition: a name ending "both stay on court" "still expects". The name carries only the flow under test. A precondition the test merely sets up (a held key, an owned upgrade, autoplay switched on) is setup, and it stays out of the name unless pressing it IS the thing tested. The standing condition the whole test class exists for is a given too, so it stays out of every name in that class. Josh, 2026-12-21, on PR #1737: "name wrong you are not testing pressing the key", then "autoplay on is the same thing also a given". `test_press_autoplay_key_and_serve_ball` became `test_serve_ball` in `test_autoplaying.gd`, and `test_press_autoplay_key` keeps its name because it tests the press. A step repeated across the tests in a class is a private helper at the bottom of the file, where the method-order check puts private methods (`_press_autoplay_key()`). The autoplay serve test, `test_autoplay_drives_sam_to_return_ball_when_switched_on_with_no_ball_in_play`, was named under the unit rule below and is due a flow-style rename.

A unit test leads with its statement, the claim the test checks, and a scenario the test sets up follows as a `when` modifier. An internal-logic test names the input and the literal result in that shape (`test_apex_returns_arc_bend_when_below_ceiling`, not the condition-first `test_apex_below_ceiling_returns_arc_bend`). A test with no scenario is a bare statement (`test_zero_bend_returns_zero`). The statement's subject is the thing under test, not whoever acts in the scene. When the test checks an object, the subject is that object in the game's own words (the shop, the feeder, the dog), not the method or function the test calls. Its verb is what that object does, in a literal word (excludes, serves, carries), and a setting drives a character, who acts. A figure of speech ("left out") and a filler qualifier ("real") go. Josh, 2026-12-13, on PR #1554: "if we use objects under test it would be shop", when I named tests `test_sellable_excludes_...` after the method. They became `test_shop_excludes_owned_ball_when_no_extra_copies_allowed` and its siblings. Setup words name the exact condition ("no ball in play", not "an empty court", which could mean no items). They describe the state at the moment the `when` names: "no ball in play" is the court when autoplay is switched on, and the test serves a ball afterwards. The name claims no more than the test sets up: a test with one ball has no "next" ball. These rules came from the autoplay serve test's rejected names: `test_with_autoplay_on_sam_returns_a_ball_put_into_play_above_him`, `test_sam_moves_to_return_a_ball_above_him_when_autoplay_is_on`, `test_autoplay_returns_the_next_ball_when_switched_on_with_an_empty_court` and `test_autoplay_drives_sam_to_return_the_next_ball_when_switched_on_with_no_ball_in_play`. Every setup word names something the test arranges. A new test takes its kind's shape even beside older siblings, and a sweep renames the existing tests to it (`feedback_test_names_flat_condition_outcome`). Depth lives in `tests/TESTING.md` and `feedback_hollow_test_tells`.

## Keep the file under the method cap

gdlint's `max-public-methods: 20` is the guard on test file size. Each test function stays one case in a flat file, so the count keeps measuring the file. When a file nears the cap, I shrink it in this order:

1. **Table one rule over many inputs.** One test with `use_parameters` over a `ParameterFactory.named_parameters` table, so each row, named `row`, reads by column name (`row.time_to_contact`). A row may carry a short trailing comment naming the case it proves (`["ball", "ball_1x", false],  # digits followed by a letter`), since a row has no name of its own and the comment is its name (the `code-comments` skill, Tests follow the same rule).
2. **Fold functions only ever called together** into one, and fold their tests with them.
3. **Split the class only when it holds two concerns**, one test file per class. When I split a class's tests by concern, each split file is named `test_<class_snake>.<concern>.gd` (`test_ball_manager.feeder_loading.gd`). Everything before the dot is the class under test.

`tests/unit/paddle/test_paddle_swing_math.gd` is the worked example: folding three timing helpers and tabling their cases took it from 20 test functions to 5. The contributor-facing form is `tests/TESTING.md`; the why is `feedback_test_file_size_by_table_fold_split`.

**Tests cover game code only.** Dev-only tooling, anything under `scripts/dev/` (the layout capture tool, the layout probe, the dev panel), gets no unit or integration tests, its pure logic included. Josh, 2026-12-09: "no dev tests" (`feedback_only_write_tests_when_asked`).

**Runtime checks run through the suite.** Booting the project (`godot --headless --path .`, a scene, `run(play)`) writes Josh's real save, so a runtime check is a test or `godot --headless --path . --import` (`feedback_playtesting_is_joshs`). I run the suite, a Godot import and any headless probe with `run_in_background: true` and act on the completion notification (`feedback_background_long_commands`). A UI layout capture through `scripts/dev/capture/capture.sh` runs on Xvfb with a throwaway save directory, and it needs no go from Josh (`reference_layout_capture_tool`).

**The suite keeps the save and settings in memory.** Since volley PR #1776, `tests/hooks/pre_run.gd` switches both before the first test, so a run leaves Josh's real files alone. One case remains: a launch with no readable save, or with an owned ball that has no recorded place, still writes the save before the hook runs. A checkout from before #1776 still writes the real save on every run.

**A stale cache clears with a script.** When a worktree's Godot or Python cache goes stale, I run `/home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh <tree>` or `/home/josh/gamedev/volley-ai/scripts/dev/clear-pycache.sh <tree>` by its full path. The rm -rf hook passes that call with no prompt. The Godot script removes `imported`, `shader_cache`, `exported`, `uid_cache.bin`, `global_script_class_cache.cfg` and `scene_groups_cache.cfg` under `.godot/`, and keeps `.godot/editor/` and `export_credentials.cfg`. Then `godot --headless --path <tree> --import` rebuilds them. The Python script removes every `__pycache__`, `.pytest_cache` and `.ruff_cache`, skipping `.git`. Each script refuses any path but the root of a volley worktree. The common case is a fresh worktree, which needs `git lfs pull` and an import before its tests mean anything. The editor's filesystem cache is a separate fix, `tools/rebuild_godot_cache.sh` in volley (`feedback_godot_fold_needs_reimport`). Josh, 2026-12-13: "can we have scripts for clear cache on godot and pycache? so minions stop asking".

## Keep tests fast (sub-5ms)

1. **Drive the system directly, do not wait for a frame.** Emit the driving signal. Call `_process(delta)` / `_physics_process(delta)` with synthetic delta. Reach for `await get_tree().process_frame` only when the SceneTree is the system under test.

2. **Lift immutable fixtures to `before_all`.** PackedScene resources, parsed dicts, pre-warmed RegEx: anything read-only across cases moves out of `before_each`.

3. **Wait on the actual condition, not the clock.** Replace `await get_tree().create_timer(N).timeout` with `await wait_for_signal(obj.signal_name, timeout_s)` or `await wait_until(func(): return obj.ready, timeout_s)`.

**Foot-gun:** Never call `autofree` / `add_child_autofree` in `before_all`. GUT frees autofree'd nodes after `after_each`, so anything autofree'd in `before_all` is freed after the first test.

**Tautology guard:** After cutting an await or lifting a fixture, the test must still fail if production breaks. If it passes against a stub that does nothing, you weakened the test; revert.

## When to stop (churn limits)

Hard caps per dispatch:
- **Three genuinely different fix attempts per failing test.** A different attempt changes the approach (file, assertion shape, setup), not a value tweak. After three, escalate.
- **Tool-call ceiling: 80 per dispatch.** Past 80 the work is churning; the brief, test, or diff is wrong.
- **Per-test wall-clock soft-cap: 5 minutes.** If a test stays red after five minutes, report the failing state and stop.

Escalation report names: the failing test (file:line, assertion that fails), the last three attempts (what changed, why it didn't work), best guess (test wrong, diff wrong, or brief incoherent), what you'd try next. The dispatcher decides. These limits are permission to stop, not permission to ship red.
