---
name: test
description: Test discipline for Volley and volley-ai. Read before writing the first test, touching test code, or naming or renaming a test in any language (GUT, Python, shell, JavaScript). The Naming section covers every test in both repos. The rest is GUT discipline, covering which tests to write, how to keep them fast, and when to stop. running.md, beside it, covers running the suite, the save it may touch, missing art and stale caches.
---

# Test discipline

**What to open.** Before running Godot at all (the suite, a probe, a capture or the game), or when a test fails on missing art or a stale cache, read [running.md](running.md). [history.md](history.md) holds where each rule came from, with Josh's words and more examples. I open it to change a rule or settle a doubtful case. `tests/TESTING.md` in volley is the contributors' version.

## What earns a test

1. **The fewest cases that each prove a different behaviour the game reaches.** Before I show tests, I name the mistake each one alone would catch, and cut any with none. Before a cut, I check the other cases against that mistake one by one. A test that restates half of another goes ([[feedback_tests_are_antagonistic_to_themselves]]).
2. **A case stays only if** a live caller drives its path, it checks something seen from outside (public state, a signal) and never a private field, and it would fail if the logic were wrong.
3. **Judge a test for its kind, its input, its assert and its name, each apart.** A test of the wrong kind can still have a wrong name, and the author needs both.
4. **The assert reads as the expectation.** The act is on its own line with a named result, each input has a name, and the expected value is named and never comes from the code under test: `assert_eq(picked, FOURTH_BALL)` ([[feedback_test_assert_state]]).

| Kind | When | How many |
|---|---|---|
| Unit | Pure logic: a static or `RefCounted` function with no node and no autoload. It ships with its tests | Usually a normal, an edge and an exceptional case per piece of logic. That is a ceiling: write only the cases it has |
| Integration | A critical path, such as a rally, a drag or a purchase, driven by real input | Few |
| Node (`tests/node/`) | Only when the behaviour exists once nodes interact and can't be lifted into a pure function, such as a split goop merging on contact | Rare. A missing one is never a review finding |
| None | Anything else, unless Josh asks. Dev tooling under `scripts/dev/`, its pure logic included | 0 |

`tests/smoke/` holds the checks that load each scene and fail on broken setup. They cover new scenes by themselves, so I add nothing there.

5. **Layout maths (where things are drawn, which thing a press lands on) gets the basic cases only,** such as pressing a ball and a ball in the second tube. No pixel edges, near misses, clamps or empty case, even one that catches a mistake ([[feedback_only_write_tests_when_asked]]).
6. **Logic tangled with a node is lifted into a pure function first.** Call it directly rather than build a scene to reach it.
7. **Cut on sight:** wiring and connection tests, a case written for coverage, a guard only an impossible call reaches, a property set on the subject that the code under test never reads, an engine guarantee checked again, and a near copy that proves the same behaviour as another (22).
8. **Game code that a test reaches draws without art.** CI has no art files, so such a failure shows only there. Draw the shape in code, or guard the draw on a loaded texture.

## Integration tests

The why behind these is [[feedback_test_logic_not_scenes]].

9. **It drives a flow that a player starts, through real input,** sent with `InputTestHelpers` (`drag`, `press_at`, `press_key`). A test in `tests/integration/` with no player action in it, such as a ball slowing by itself, is the wrong kind. One that calls the code for its main step, such as storing the ball in the Kit directly, skips the input, and that is a fault even when the rest is right. Setting up the start directly is fine.
10. **Name the player action that starts it and the critical path it covers,** before writing it, in a bug fix too. Then read the names already in the file, and your other new ones beside them. If the actions match one, change that test. A name that swaps only the ball, key, place, gesture or input device is the sign. Instead of a click test, a tap test and a drag test for one feature, write the flow as the player plays it, from taking part to the result they see: `test_drag_sam_then_click_halo_and_see_him_return_ball`.
11. **Edge cases do not get one.** They go in a unit test when the logic lifts out, or ride on the critical path.
12. **A bug's reproduction is not a critical path.** It gets a unit test if its rule lifts out. If it needs a node, it is a node test that sends the action (`paddle_up`), not a key.
13. **It covers one flow, with several checks along it, and stops there.** A step outside the player's action gets its own test. A name that joins two actions with "and" is the sign to check: buying a ball and dropping it on the court is one flow, but closing the board is not part of buying an upgrade.
14. **It checks an effect:** a ball lands, soul is spent. An action with no effect gets no test of any kind. No test, and no assert inside one, claims that one system leaves another alone. The code path is the evidence for that.
15. **Wiring only a developer reaches is not a flow.** Pure logic it calls in game code gets unit tests, and the rest stays untested, even when a reviewer asks.

## Naming

One scheme names every test in both repos. A name that does not fit gets a full rename, or the test goes ([[feedback_test_names_every_test]]).

16. **Every name** says what it tests in plain words that make sense without the code.
    - The code's names for things, and plain words for states: `test_ball_resting_beside_drop_point_is_on_stack`, not `..._when_out_rest_in_its_column`.
    - No figure of speech: `..._when_soul_is_too_little`, not `an_item_out_of_reach`. A ball past Sam's racket is literally out of reach, so there it stays.
    - No more than the test shows. With one ball there is no "next" ball.
    - No "the", "a", "an", "its" or other words that carry nothing. Each word keeps its role, so a verb does not become a noun.
    - A number only when that number is the behaviour. `test_paddle_reaches_target_when_given_enough_time` says it in words, where `..._300_pixels_away_in_0_5_seconds` only names a measured point.
    - The exact relation, with neither a vague amount nor a measured one: `..._when_paddle_rests_below_floor_bound`, not `a_hair_below` or `0_4_pixels_below`. The exact amount goes in the test's named constant (`RESTING_OVERSHOOT_Y`).
    - A quantity stated in a test comment is a number with its unit: "1.1 px past the floor bound", not "just past".
17. **A unit or node test states its claim, then `when` and the setup:** `test_shop_excludes_owned_ball_when_no_extra_copies_allowed`. With no setup, the claim stands alone: `test_zero_bend_returns_zero`.
    - A state that says which subject is meant may sit beside it: `test_ball_resting_beside_drop_point_is_on_stack`. What the test sets up around the subject goes after `when`.
    - The subject is the thing under test in the game's words, not the function called. It is the player only when the player's action is under test.
    - The verb is what that thing literally does (serves, carries, excludes). A setting drives a character, and the character acts.
    - Every verb fits its subject, in the setup too: a count is recorded, a ball is played.
    - Internal logic names the input and the exact result: `test_apex_returns_arc_bend_when_below_ceiling`.
    - The setup is the exact condition in the game's term at the moment the `when` names ("no ball in play", not "an empty court"). It names only what the test arranges, never that something was called.
18. **An integration test names the player's flow, from the action to what the player gets or sees:** `test_buy_ball_and_drop_it_on_court`, `test_reopen_game_and_see_soul_earned_while_closed`.
    - **Every verb in it is the player's:** buy, drop, choose, reopen, get, see. The player is implied and never named. I read the name verb by verb and ask who does each one. Sam counts as the player while the player drives him, so "score" or "hit ball" is the player's. When anything else acts, Sam playing alone included, the name states an expectation and is wrong. What comes after "see" is what the player watches, so there anyone may act: "see Sam return it".
    - It ends on what the player gets or sees, which is what the test checks. A name that stops at the action is too short.
    - It has no `when`.

    | Wrong | Why | Right |
    |---|---|---|
    | `test_buy_two_balls_and_both_stay_on_court` | The balls stay, so it is an expectation | `test_buy_two_balls_and_drop_both_on_court` |
    | `test_serve_ball_and_sam_returns_it` | Sam returns it | `test_serve_ball_and_see_sam_return_it` |
    | `test_ball_is_stored_when_dropped_on_kit` | A unit name: the ball is the subject, with a `when` | `test_drop_ball_on_kit_and_see_it_stored` |
    | `test_close_and_reopen_game` | Stops at the action | `test_reopen_game_and_see_soul_earned_while_closed` |
    | `test_press_autoplay_key_and_serve_ball`, where the test checks the return | The key is only setup here | `test_serve_ball_and_see_sam_return_it` |
    | `test_press_helping_hand_key` | The press is what is tested, so it stays, but the name stops at the action | `test_press_helping_hand_key_and_see_tag_say_on_then_off` |

    `test_press_autoplay_key_and_serve_ball` is a past name. "Autoplay" is gone from the code and its test names ([[project_player_is_the_hand]]).

    - Setup stays out: a held key, an owned upgrade, and whatever the whole class assumes, such as Sam playing alone. A key press is in the name only when the press is what is tested.
    - A step repeated across a class is a private helper at the bottom of the file.
19. **Outside GUT, a test is a unit test** unless the player drives a flow. A string label is the same sentence with spaces and states the result: `guard denies sleep when inside loop body`. File names keep each tool's habit (`test_x.py`, `x.test.sh`, `x.test.js`).
20. **A new test takes this shape even beside older ones that do not.**

## Keep the file under the method cap

gdlint's `max-public-methods: 20` guards the size, so each function stays one case in a flat file, with no inner test classes. Near the cap, in this order ([[feedback_test_file_size_by_table_fold_split]]):

21. **First, one calculation over several values becomes one table:** `use_parameters` over `ParameterFactory.named_parameters`, each row named `row` and read by column (`row.time_to_contact`). The name is true of every row. A row may carry a short comment naming its case. One or two rows stay plain tests. If plain tests still take the file over the cap, one function's tests move to a concern file (24).
22. **Rows that prove the same behaviour at different numbers are one test.** In unit tests, a function that returns `true` or `false` gets one plain test per behaviour instead, named with its answer: `test_ball_out_of_reach_is_not_caught`.
23. **Then, functions only ever called together are folded into one,** with their tests. `tests/unit/paddle/test_paddle_swing_math.gd` is the worked example of tables and folding.
24. **Last, a class that holds two concerns is split,** and its tests follow each new class. A class's file is `test_<class_snake>.gd`, and one for a single concern of it is `test_<class_snake>.<concern>.gd`.

## Keep tests fast

A unit test runs in under 5 ms. An integration test keeps real input and real physics, and its waits cost almost no time, because the suite runs frames flat out.

25. **In a unit test, drive the system directly.** Call the function, emit the signal, or call `_process(delta)` or `_physics_process(delta)` with a made-up delta. That never steps the physics server, so nothing collides, and it is no use in an integration test. Await a frame only when the scene tree is what is tested.
26. **Move fixtures that never change to `before_all`:** scenes, parsed dictionaries, compiled RegEx. Never `autofree` or `add_child_autofree` there, because GUT frees them after the first test.
27. **Wait on the condition, not the clock:** `wait_for_signal(obj.signal_name, timeout)` or `wait_until(func(): return obj.ready, timeout)`.
28. **After either change, the test must still fail when production breaks.** If a stub that does nothing passes, undo it.

## When to stop

Hard caps for each dispatch. They allow stopping, never shipping red.

29. **Three different attempts at a failing test.** Different means a new approach, not a new value.
30. **80 tool calls,** or **five minutes on one red test.** Past that, the brief, the test or the diff is wrong.
31. **Then report:** the test and the failing assert at file:line, the last three attempts and why each failed, whether the test, the diff or the brief looks wrong, and what I would try next. The dispatcher decides.
