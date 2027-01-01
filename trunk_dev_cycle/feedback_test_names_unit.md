---
name: feedback_test_names_unit
description: "FIRES WHEN naming a unit test, or any test outside GUT (Python, shell, JavaScript), which takes this shape too. A unit test names what it tests in literal plain words, with no figure of speech and no jargon like register. It leads with its statement, the claim the test checks, and a scenario the test sets up follows as a `when` modifier, never a leading `with ...` clause. Its subject is the object under test in the game's own words (the shop, the feeder, the dog), never the method or function name. Its verb is what that object really does, in a literal word (excludes, serves, carries), never a figure of speech (left out). A filler qualifier (real) goes (test_shop_excludes_owned_ball_when_no_extra_copies_allowed, not test_sellable_excludes_... or test_owned_ball_is_left_out_...). Its setup words name the exact condition in the game's own term (in play, not up) at the moment the `when` names, never that the function was called or asked. Each verb fits its own subject (a count is recorded, a ball is played). The name claims no more than the test sets up (test_item_cannot_be_bought_when_soul_is_too_little, test_apex_returns_arc_bend_when_below_ceiling, and a bare statement test_zero_bend_returns_zero). A sweep renames existing tests to the shape."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_names_flat_condition_outcome
  originSessionId: 8f4fd896-bb88-4628-ba4c-a8131cc0567b
---

## Unit tests lead with their statement

**The name leads with its statement.** I open every unit test name on the claim the test checks (`test_ball_goes_down`). Josh, 2026-12-12, asked whether the shape applies to internal-logic tests too: "yes applies to all". He narrowed it the same day, when integration tests took the flow shape ([[feedback_test_names_integration]]). It replaces the condition-first `condition_<verb>_value` shape (`test_apex_below_ceiling_returns_arc_bend`). A scenario the test sets up follows as a `when` modifier, naming the environment the test runs under (`test_ball_goes_down_when_sam_hits_down`). A leading `with ...` clause reads as the whole test's context and leaves no statement. Every setup word in the name names something the test arranges.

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

**The statement is something the subject can do.** I pick the verb the subject really performs. A setting drives a character, who acts. Josh rejected a sixth name, `test_autoplay_returns_the_next_ball_when_switched_on_with_an_empty_court`, because "autoplay is a setting cannot hit balls". Autoplay drives Sam. Sam hits. When the action under test is the player's own, such as the takeover in `test_player_takes_over_once_when_steering_while_input_is_blocked`, the player is the thing under test, so the player is the subject. Josh, 2026-12-28, on that node test in PR #1824, when its name had Sam as its subject: "sam does not ask player presses". The rest is my reading, not his words. An integration test still leaves the player out of its name ([[feedback_test_names_integration]]).

**Setup words name the exact condition.** A word with two readings names neither. Josh, on the same sixth name: "empty court could mean no items you mean no balls in play". I use the game's own term, the one the code uses. On PR #1893 I wrote `test_predicts_feeder_serves_first_when_no_ball_is_up`. Josh, 2027-01-01: "when no ball is up?", then "change the name". It became `..._when_no_ball_is_in_play`. The general rule is my reading, not his words.

**The `when` names the condition itself.** That a function was called or asked is the test's own act, not a condition. On the same PR I wrote `test_record_uses_nearest_number_of_balls_when_asked_for_one_never_played`. Josh: "asked for one?" ("one" also read as one ball). My replacement ended `..._when_exact_count_was_never_played`. Josh: "how is count played?" Each verb fits its own subject: a count is recorded, a ball is played. It became `test_miss_rate_comes_from_nearest_ball_count_when_exact_count_has_no_record`. Both rules are my reading, not his words.

**Setup words describe the state at the moment the `when` names.** The test may change that state afterwards. In the accepted name, "no ball in play" is the court when autoplay is switched on, and the test serves its one ball afterwards.

**The name claims no more than the test sets up.** Each word in the statement matches something the test arranges or checks. A test with one ball has no "next" ball. Josh rejected a seventh name, `test_autoplay_drives_sam_to_return_the_next_ball_when_switched_on_with_no_ball_in_play`: "too specific now we dont test next ball as only one ball in test".

He accepted `test_autoplay_drives_sam_to_return_ball_when_switched_on_with_no_ball_in_play`. It was an integration test named in the unit shape, and it is now `test_serve_ball_and_see_sam_return_it`. I take the flow shape from the integration examples in [[feedback_test_names_integration]], not from this name.

Wrong-style tell (prose creep on an internal test): adjectives/adverbs doing felt work (`gentle`, `harder`), verbs describing a feeling not a result (`lands`, `loft`). State the input and the literal outcome.

**A sweep renames existing tests to the shape.** A new test takes its kind's shape even when its siblings predate it. The names already in the suite get renamed by a sweep in its own PR ([[feedback_sweeps_get_their_own_pr]]), rather than copied by the next test.
