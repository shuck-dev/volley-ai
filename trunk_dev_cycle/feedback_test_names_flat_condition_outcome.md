---
name: feedback_test_names_flat_condition_outcome
description: "FIRES WHEN naming a GUT test. A test name reads as a plain sentence to someone who has not opened the code, with a state in plain words (test_ball_resting_beside_drop_point_is_on_stack, not test_ball_is_on_stack_when_out_rest_in_its_column). Every test name, unit, node or integration, drops connecting words that carry no meaning (the, a, an, its) and keeps each word in its plain grammatical role, never turning a verb into a noun (test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more, not test_the_dog_takes_its_carry). A unit test and an integration test take different name shapes. A unit test names what it tests in literal plain words, with no figure of speech and no jargon like register. A quantity, in a name, comment or doc, is its number with its unit (rests_0_4_pixels_below_floor_bound, not a_hair_below_the_floor_bound). It leads with its statement, the claim the test checks, and a scenario the test sets up follows as a `when` modifier, never a leading `with ...` clause. Its subject is the object under test in the game's own words (the shop, the feeder, the dog), never the method or function name. Its verb is what that object really does, in a literal word (excludes, serves, carries), never a figure of speech (left out). A filler qualifier (real) goes (test_shop_excludes_owned_ball_when_no_extra_copies_allowed, not test_sellable_excludes_... or test_owned_ball_is_left_out_...). Its setup words name the exact condition at the moment the `when` names, and it claims no more than the test sets up (test_item_cannot_be_bought_when_soul_is_too_little, test_apex_returns_arc_bend_when_below_ceiling, and a bare statement test_zero_bend_returns_zero). An integration test names the player's flow in plain words, starting at the action, with the player implied, articles dropped, and no stated expectation or `when` (test_buy_ball_and_drop_it_on_court, test_let_go_before_paying_and_get_soul_back). It carries only the flow under test: a precondition the test merely sets up (a held key, an owned upgrade, autoplay switched on) is setup and stays out of the name unless pressing it IS the thing tested, and so does the standing condition the whole test class exists for (test_serve_ball in test_autoplaying.gd, not test_press_autoplay_key_and_serve_ball or test_serve_ball_with_autoplay_on). A step repeated across the tests in a class is a private helper at the bottom of the file, where the method-order check puts private methods (_press_autoplay_key()). One flow may make several checks. I write no test for an action with no effect, integration or unit (dropping a bought ball back on the shop). A test checks the effect of an action. A sweep renames existing tests to the shape."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_behaviour
  originSessionId: 8f4fd896-bb88-4628-ba4c-a8131cc0567b
---

I name a test by what it tests, and the kind of test decides the shape. Josh, 2026-12-12: "integration tests are different so dont exactly follow the unit test rules, they are all about the player and the flow in general".

- **Unit test, an internal value or mechanism with no player in sight:** I name the input and the literal result, statement first. Right for a pure-logic unit like `CourtPhysics.arc_acceleration`, where the thing under test IS the internals. The statement leads and the input follows as a `when` modifier. A test that sets up no scenario is a bare statement.
  - `test_apex_returns_arc_bend_when_below_ceiling` (not `_uses_the_tuned_bend`)
  - `test_apex_equals_height_max_when_clamped` (not `_lands_at_the_ceiling`)
  - `test_zero_bend_returns_zero`, a bare statement with no `when`
- **Integration test, a flow the player drives:** I name the flow in plain words (Integration tests name the player's flow, below). The SAME physics fact named at the ball/gameplay layer belongs to a player's flow. At the `CourtPhysics` return-value layer it gets input-and-result. The layer the test sits at decides, not the underlying fact.

**The name is literal.** I write each name in plain words that name a thing the test sets up, does or checks. A figure of speech (an item "out of reach", a "freshly loaded" court, a ball that "waits") makes the reader translate it back to the real condition. Josh, 2026-12-08, on #1451 and #1452:

- `test_an_item_out_of_reach_cannot_be_bought` ("a bit of a metaphor") became `test_too_little_soul_cannot_buy_an_item`. In the unit statement-first shape, with its articles dropped, it is `test_item_cannot_be_bought_when_soul_is_too_little`.
- `test_a_bought_item_stands_in_a_freshly_loaded_court` ("freshly loaded court?") became `test_a_bought_item_is_in_the_court_when_it_loads`.
- `test_the_starting_ball_waits_on_the_court_when_a_new_game_opens` ("balls dont wait") became `test_a_new_game_starts_with_the_old_ball_on_the_court`.
- `test_autoplay_still_reaches_low_ball_when_resting_a_hair_below_the_floor_bound` became `test_autoplay_reaches_low_ball_when_paddle_rests_0_4_pixels_below_floor_bound`. Josh, 2026-12-21, on PR #1737: "a hair is not specific".

**The name reads as a plain sentence to someone who has not opened the code.** I use the code's names for things (the drop point, the stack) and say a state in plain words (resting). Its constant stays in the docstring, where the link is clickable (the `code-comments` skill). On PR #1780 I named a test `test_ball_is_on_stack_when_out_rest_in_its_column`, spelling out `OUT_REST` and adding "column", a word of my own. Josh, 2026-12-23: "test_ball_is_on_stack_when_out_rest_in_its_column what". It became `test_ball_resting_beside_drop_point_is_on_stack`. My first fix said "near", which was wrong too, since a ball high above the point still counts. In unit tests, a yes or no rule gets one plain test per case ([[feedback_test_file_size_by_table_fold_split]]).

**A quantity is its number.** I state an amount in a name, a comment or a doc as the number with its unit, never a figure of speech ("a hair") or a vague measure ("just past"). On PR #1737 the paddle rested 0.4 px past the floor bound. The comment "grounded a hair past the floor" became "grounded 0.4 px past the floor bound", and "just past the tolerance" became "1.1 px past the floor bound", in `tests/unit/paddle/ai/test_paddle_ai_reach.gd`.

A test of a calculation says what it predicts, so it never reads as the live object. Josh, 2026-12-17, on PR #1649: "for the test flight it is not clear these are calculations not flights". `test_flight_arrives_at_start_height_after_travel_time_when_flying_straight` became `test_predicts_arrival_at_start_height_after_travel_time_when_flying_straight` ([[feedback_full_words_no_abbreviations]]).

## Every name keeps only the words that carry meaning

**I drop the connecting words.** Every test name, unit, node and integration alike, leaves out articles and other connecting words that carry no meaning ("the", "a", "an", "its"). Josh, 2026-12-13, on PR #1533's unit tests: "for tests contecting words can be killed like the a". `test_the_dog_takes_all_the_balls_it_can_carry_when_the_feeder_has_room_for_more` became `test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more`. "Its" drops too. Josh, later that day, shown `test_feeder_serves_its_loaded_ball_into_play` becoming `test_feeder_serves_loaded_ball_into_play` and seven more like it: "yeah drop". The older names above that keep their articles take the cut in a sweep.

**I use each word in its plain grammatical role.** A verb stays a verb, so the name says what the subject can do rather than turning the action into a noun. Josh, on the same PR: "carry is not really a noun here". The dog's "its carry" became "all balls it can carry".

## Integration tests name the player's flow

**I name the flow the player drives, starting at the action.** The name reads as what the player does, in order, in plain words: `test_buy_ball_and_drop_it_on_court`, `test_buy_two_balls_and_drop_both_on_court`, `test_let_go_before_paying_and_get_soul_back`. Josh, 2026-12-12, on these names:

- **The player is implied.** Every integration test is the player acting, so the name leaves the player out. Josh: "player in name is redundant".
- **Articles drop**, as in every test name (above). "Buy ball", not "buy a ball". Josh: "for stuff like this a can drop".
- **The name states no expectation and no `when`.** The checks inside the test carry what should hold. Josh, of a name ending "both stay on court": it "still expects". The flow's own last step ("get soul back") stays, because the player does it.

**The name carries only the flow under test.** A precondition the test merely sets up (a held key, an owned upgrade, autoplay switched on) is setup. It stays out of the name unless pressing it IS the thing tested. Josh, 2026-12-21, on PR #1737 in `tests/integration/test_autoplaying.gd`: I named two tests `test_press_autoplay_key_and_serve_ball` and `test_press_autoplay_key_and_return_low_ball`. He said first that the key press should be a helper ("press key is given"). Then he said "name wrong you are not testing pressing the key". They became `test_serve_ball_with_autoplay_on` and `test_serve_low_ball_with_autoplay_on`. `test_press_autoplay_key` keeps its name because it tests the press.

**The class's standing condition is a given too.** The condition the whole test class exists for stays out of every name in that class. In `test_autoplaying.gd` every test runs with autoplay on. Josh, the same day: "autoplay on is the same thing also a given". The final names are `test_press_autoplay_key`, `test_serve_ball` and `test_serve_low_ball`.

**A step repeated across the tests in a class is a private helper at the bottom of the file.** I move the step into one private method and call it from each test, so each body reads as its flow. The helper sits below every test, where the method-order check (`.ci/gdscript/check_method_order.py`) puts private methods after public ones. On PR #1737 the key press moved into `_press_autoplay_key()` at the end of `test_autoplaying.gd`.

**One flow makes several checks.** An integration test checks what it needs to along its one flow. I keep those checks in that one test, rather than splitting the flow into one claim per test.

**I write no test for an action with no effect.** Dropping a bought ball back on the shop has no effect, so it gets neither an integration nor a unit test. A test checks the effect of an action: a ball lands on the court, soul is spent, an upgrade unlocks. Josh, 2026-12-12, of a test dropping a bought ball back on the shop: "not a flow we expect to do anything". I first moved that check into a unit test. Later that day he replaced that home: "actually these paths dont need tests".

## Unit tests lead with their statement

**The name leads with its statement.** I open every unit test name on the claim the test checks (`test_ball_goes_down`). Josh, 2026-12-12, asked whether the shape applies to internal-logic tests too: "yes applies to all". He narrowed it the same day, when integration tests took the flow shape above. It replaces the condition-first `condition_<verb>_value` shape (`test_apex_below_ceiling_returns_arc_bend`). A scenario the test sets up follows as a `when` modifier, naming the environment the test runs under (`test_ball_goes_down_when_sam_hits_down`). A leading `with ...` clause reads as the whole test's context and leaves no statement. Every setup word in the name names something the test arranges.

The rules below came from PR #1519's integration test, named under this unit rule before integration tests took the flow shape. Each rule holds for unit tests. Josh, 2026-12-12, rejected four names in order:

- `test_a_ball_served_after_autoplay_is_on_is_played_back` ("unclear name").
- `test_autoplay_switched_on_with_no_ball_returns_the_next_serve`: the test serves one ball, so it has no "next" serve.
- `test_autoplay_switched_on_before_a_serve_returns_it`: the test has no serve.
- `test_with_autoplay_on_sam_returns_a_ball_put_into_play_above_him`: the "with" frames the whole test.

**The statement's subject is the thing under test.** I make the subject the unit the test checks, not whoever happens to act in the scene. In #1519 the unit under test is autoplay. Josh rejected a fifth name for that reason, `test_sam_moves_to_return_a_ball_above_him_when_autoplay_is_on` ("autoplay is the statement under test not sam").

**I name the object under test in the game's own words.** When a unit test checks an object, the subject is that object as the game names it: the shop, the feeder, the dog. The method or function the test calls is code, not the subject. The verb is what that object does, in a literal word: excludes, serves, carries. A figure of speech goes, and so does a filler qualifier. Josh, 2026-12-13, on PR #1554's unit tests:

- `test_owned_ball_is_left_out_when_no_extra_copies_are_allowed`: "left out?" names no real action.
- `test_real_old_ball_is_never_sellable`: "is real needed there?"
- I renamed them `test_sellable_excludes_...` after the method. Josh: "if we use objects under test it would be shop".

The final names are `test_shop_excludes_starting_balls`, `test_shop_excludes_old_ball_when_extra_copies_allowed`, `test_shop_excludes_owned_ball_when_no_extra_copies_allowed` and `test_shop_excludes_ball_once_owned_count_exceeds_extra_copies`.

**The statement is something the subject can do.** I pick the verb the subject really performs. A setting drives a character, who acts. Josh rejected a sixth name, `test_autoplay_returns_the_next_ball_when_switched_on_with_an_empty_court`, because "autoplay is a setting cannot hit balls". Autoplay drives Sam. Sam hits.

**Setup words name the exact condition.** A word with two readings names neither. Josh, on the same sixth name: "empty court could mean no items you mean no balls in play".

**Setup words describe the state at the moment the `when` names.** The test may change that state afterwards. In the accepted name, "no ball in play" is the court when autoplay is switched on, and the test serves its one ball afterwards.

**The name claims no more than the test sets up.** Each word in the statement matches something the test arranges or checks. A test with one ball has no "next" ball. Josh rejected a seventh name, `test_autoplay_drives_sam_to_return_the_next_ball_when_switched_on_with_no_ball_in_play`: "too specific now we dont test next ball as only one ball in test".

He accepted `test_autoplay_drives_sam_to_return_ball_when_switched_on_with_no_ball_in_play`. It is an integration test named in the unit shape, so it is due a flow-style rename. I take the flow shape from the integration examples above, not from this name.

Wrong-style tell (prose creep on an internal test): adjectives/adverbs doing felt work (`gentle`, `harder`), verbs describing a feeling not a result (`lands`, `loft`). State the input and the literal outcome.

**A sweep renames existing tests to the shape.** A new test takes its kind's shape even when its siblings predate it. The names already in the suite get renamed by a sweep in its own PR ([[feedback_sweeps_get_their_own_pr]]), rather than copied by the next test.

**Why:** Josh, 2026-06-03 #852: "reasoning, same as the difference between system and user stories." Not one global style; the actor call applied per test. I over-generalised to "flat always" first, and again to "statement first for all" on 2026-12-12. Structure rule in `reference_godot_testing_frameworks` (file=surface, func=sentence); this is the name-selection rule on top. Lives in `tests/TESTING.md`.
