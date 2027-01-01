---
name: feedback_test_names_every_test
description: "FIRES WHEN naming, renaming or reviewing the name of any test, in any language and in either repo (GUT, Python, shell hook tests, JavaScript plugin tests). One scheme covers them all, and a name that does not work under it gets a full rename or its test is deleted. A string label is the same sentence with spaces and states the expected result (guard denies sleep when inside loop body, not until loop body). A test name reads as a plain sentence to someone who has not opened the code, with a state in plain words (test_ball_resting_beside_drop_point_is_on_stack, not test_ball_is_on_stack_when_out_rest_in_its_column). Every test name, unit, node or integration, drops connecting words that carry no meaning (the, a, an, its) and keeps each word in its plain grammatical role, never turning a verb into a noun (test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more, not test_the_dog_takes_its_carry). A name says the exact relation (rests_below_floor_bound), with neither a vague amount (a_hair_below) nor a measured one (0_4_pixels_below), and a number goes in only when it is the behaviour. A quantity stated in a comment or doc is its number with its unit."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_names_flat_condition_outcome
  originSessionId: 8f4fd896-bb88-4628-ba4c-a8131cc0567b
---

## One scheme covers every test

**I name every test by this scheme, in every language and in both repos**: GUT, Python, shell hook tests and JavaScript plugin tests. When a name does not work under the scheme, I rename it in full or delete the test. Josh, 2026-12-26: "all tests can have the same scheme, if it does not work it needs full rename or delete". Corrects: my suggestion that day to leave the shell and JavaScript tests as they were, because the naming rules covered GUT only.

How I apply it outside GUT is my reading, not Josh's words:

- **They are unit tests**, so they take the unit shape ([[feedback_test_names_unit]]): statement first, the object under test as subject, an optional `when`, no articles or possessives. The flow shape stays for tests where the player drives a flow ([[feedback_test_names_integration]]).
- **A string label is the same sentence with spaces instead of underscores.** The shell `expect` helpers and JavaScript `it` take one. The label states the expected result itself: `guard denies sleep when inside loop body`, not `until loop body`.
- **The scheme covers the names of test cases.** File names keep each tool's convention (`test_x.py`, `x.test.sh`, `x.test.js`).

## The name is a literal, plain sentence

**The name is literal.** I write each name in plain words that name a thing the test sets up, does or checks. A figure of speech (an item "out of reach", a "freshly loaded" court, a ball that "waits") makes the reader translate it back to the real condition. Josh, 2026-12-08, on #1451 and #1452:

- `test_an_item_out_of_reach_cannot_be_bought` ("a bit of a metaphor") became `test_too_little_soul_cannot_buy_an_item`. In the unit statement-first shape, with its articles dropped, it is `test_item_cannot_be_bought_when_soul_is_too_little`.
- `test_a_bought_item_stands_in_a_freshly_loaded_court` ("freshly loaded court?") became `test_a_bought_item_is_in_the_court_when_it_loads`.
- `test_the_starting_ball_waits_on_the_court_when_a_new_game_opens` ("balls dont wait") became `test_a_new_game_starts_with_the_old_ball_on_the_court`.
- `test_autoplay_still_reaches_low_ball_when_resting_a_hair_below_the_floor_bound` is now `test_sam_reaches_low_ball_when_paddle_rests_below_floor_bound`. Josh, 2026-12-21, on PR #1737: "a hair is not specific". I answered by putting the measured 0.4 pixels in the name. Josh, 2027-01-01, on PR #1908: "test_sam_reaches_low_ball_when_paddle_rests_0_4_pixels_below_floor_bound() too specific".

**The name reads as a plain sentence to someone who has not opened the code.** I use the code's names for things (the drop point, the stack) and say a state in plain words (resting). Its constant stays in the docstring, where the link is clickable (`CODE_STYLE.md`, Comments). On PR #1780 I named a test `test_ball_is_on_stack_when_out_rest_in_its_column`, spelling out `OUT_REST` and adding "column", a word of my own. Josh, 2026-12-23: "test_ball_is_on_stack_when_out_rest_in_its_column what". It became `test_ball_resting_beside_drop_point_is_on_stack`. My first fix said "near", which was wrong too, since a ball high above the point still counts. In unit tests, a function that returns `true` or `false` gets one plain test per behaviour ([[feedback_test_file_size_by_table_fold_split]]).

**A quantity in a comment or a doc is its number.** When I state an amount there, I give the number with its unit, never a figure of speech ("a hair") or a vague measure ("just past"). On PR #1737 the paddle rested 0.4 px past the floor bound. The comment "grounded a hair past the floor" became "grounded 0.4 px past the floor bound", and "just past the tolerance" became "1.1 px past the floor bound", in `tests/unit/paddle/ai/test_paddle_ai_reach.gd`.

**A name says the relation exactly, and a number belongs in it only when that number is the behaviour.** The low ball test proves that Sam reaches the ball from below the floor bound, so its name says "below floor bound", with neither a vague amount nor a measured one. The exact amount goes in the test's named constant, here `RESTING_OVERSHOOT_Y`. `test_paddle_at_full_speed_cannot_reach_target_300_pixels_away_in_0_5_seconds` names a measured point, so its numbers stay in the test body and the name says the behaviour in words. This is how I reconcile "a hair is not specific" with Josh's "too specific" about the 0.4 pixels and his 2026-12-26 answer to PR #1787, "paddle ai reach tests are too specific". The reconciliation is my reading, not his words ([[feedback_test_file_size_by_table_fold_split]]).

A test of a calculation says what it predicts, so it never reads as the live object. Josh, 2026-12-17, on PR #1649: "for the test flight it is not clear these are calculations not flights". `test_flight_arrives_at_start_height_after_travel_time_when_flying_straight` became `test_predicts_arrival_at_start_height_after_travel_time_when_flying_straight` ([[feedback_full_words_no_abbreviations]]).

## Every name keeps only the words that carry meaning

**I drop the connecting words.** Every test name, unit, node and integration alike, leaves out articles and other connecting words that carry no meaning ("the", "a", "an", "its"). Josh, 2026-12-13, on PR #1533's unit tests: "for tests contecting words can be killed like the a". `test_the_dog_takes_all_the_balls_it_can_carry_when_the_feeder_has_room_for_more` became `test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more`. "Its" drops too. Josh, later that day, shown `test_feeder_serves_its_loaded_ball_into_play` becoming `test_feeder_serves_loaded_ball_into_play` and seven more like it: "yeah drop". The older names above that keep their articles take the cut in a sweep.

**I use each word in its plain grammatical role.** A verb stays a verb, so the name says what the subject can do rather than turning the action into a noun. Josh, on the same PR: "carry is not really a noun here". The dog's "its carry" became "all balls it can carry".
