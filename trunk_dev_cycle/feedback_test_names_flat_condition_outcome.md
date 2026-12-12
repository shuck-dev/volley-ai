---
name: feedback_test_names_flat_condition_outcome
description: "FIRES WHEN naming a GUT test. Name it by what it tests, the same call as system-vs-user story: tests an internal value/mechanism (no player) = name input and result; tests a player-observable behaviour = name the behaviour. Literal plain words, the condition and the outcome, no figure of speech (test_an_item_cannot_be_bought_when_soul_is_too_little), no jargon like register. Every test name, internal and integration alike, leads with its statement, the claim the test checks, and a scenario the test sets up follows as a `when` modifier, never a leading `with ...` clause. The statement's subject is the thing under test, not whoever acts in the scene, and its verb is something that subject can do. Setup words name the exact condition as it stands at the moment the `when` names, and the name claims no more than the test sets up (test_autoplay_drives_sam_to_return_ball_when_switched_on_with_no_ball_in_play; internal: test_apex_returns_arc_bend_when_below_ceiling, and a bare statement test_zero_bend_returns_zero when the test sets up no scenario). A sweep renames existing tests to this shape."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_behaviour
  originSessionId: 8f4fd896-bb88-4628-ba4c-a8131cc0567b
---

Name a test by what it tests, decided the same way a ticket is system-story vs user-story: who is the actor, what do they observe.

- **Internal value or mechanism, no player in sight:** I name the input and the literal result, statement first. Right for a pure-logic unit like `CourtPhysics.arc_acceleration`, where the thing under test IS the internals. The statement leads and the input follows as a `when` modifier. A test that sets up no scenario is a bare statement.
  - `test_apex_returns_arc_bend_when_below_ceiling` (not `_uses_the_tuned_bend`)
  - `test_apex_equals_height_max_when_clamped` (not `_lands_at_the_ceiling`)
  - `test_zero_bend_returns_zero`, a bare statement with no `when`
- **Player-observable behaviour:** name the behaviour the player sees (a dragged ball heads back down). The SAME physics fact named at the ball/gameplay layer gets the behaviour form; at the `CourtPhysics` return-value layer it gets input-and-result. The layer the test sits at decides, not the underlying fact.

**The name is literal.** I write the condition and the outcome in plain words, each naming a thing the test sets up or checks. A figure of speech (an item "out of reach", a "freshly loaded" court, a ball that "waits") makes the reader translate it back to the real condition. Josh, 2026-12-08, on #1451 and #1452:

- `test_an_item_out_of_reach_cannot_be_bought` ("a bit of a metaphor") became `test_too_little_soul_cannot_buy_an_item`. In the statement-first shape it is `test_an_item_cannot_be_bought_when_soul_is_too_little`.
- `test_a_bought_item_stands_in_a_freshly_loaded_court` ("freshly loaded court?") became `test_a_bought_item_is_in_the_court_when_it_loads`.
- `test_the_starting_ball_waits_on_the_court_when_a_new_game_opens` ("balls dont wait") became `test_a_new_game_starts_with_the_old_ball_on_the_court`.

**The name leads with its statement.** I open every test name on the claim the test checks (`test_ball_goes_down`), an internal-logic test as much as an integration test. Josh, 2026-12-12, asked whether the shape applies to internal-logic tests too: "yes applies to all". It replaces the condition-first `condition_<verb>_value` shape (`test_apex_below_ceiling_returns_arc_bend`). A scenario the test sets up follows as a `when` modifier, naming the environment the test runs under (`test_ball_goes_down_when_sam_hits_down`). A leading `with ...` clause reads as the whole test's context and leaves no statement. Every setup word in the name names something the test arranges. Josh, 2026-12-12, on PR #1519's integration test, rejected four names in order:

- `test_a_ball_served_after_autoplay_is_on_is_played_back` ("unclear name").
- `test_autoplay_switched_on_with_no_ball_returns_the_next_serve`: the test serves one ball, so it has no "next" serve.
- `test_autoplay_switched_on_before_a_serve_returns_it`: the test has no serve.
- `test_with_autoplay_on_sam_returns_a_ball_put_into_play_above_him`: the "with" frames the whole test.

**The statement's subject is the thing under test.** I make the subject the unit the test checks, not whoever happens to act in the scene. In #1519 the unit under test is autoplay. Josh rejected a fifth name for that reason, `test_sam_moves_to_return_a_ball_above_him_when_autoplay_is_on` ("autoplay is the statement under test not sam").

**The statement is something the subject can do.** I pick the verb the subject really performs. A setting drives a character, who acts. Josh rejected a sixth name, `test_autoplay_returns_the_next_ball_when_switched_on_with_an_empty_court`, because "autoplay is a setting cannot hit balls". Autoplay drives Sam. Sam hits.

**Setup words name the exact condition.** A word with two readings names neither. Josh, on the same sixth name: "empty court could mean no items you mean no balls in play".

**Setup words describe the state at the moment the `when` names.** The test may change that state afterwards. In the accepted name, "no ball in play" is the court when autoplay is switched on, and the test serves its one ball afterwards.

**The name claims no more than the test sets up.** Each word in the statement matches something the test arranges or checks. A test with one ball has no "next" ball. Josh rejected a seventh name, `test_autoplay_drives_sam_to_return_the_next_ball_when_switched_on_with_no_ball_in_play`: "too specific now we dont test next ball as only one ball in test".

He accepted `test_autoplay_drives_sam_to_return_ball_when_switched_on_with_no_ball_in_play`. Its subject is autoplay, the thing under test. Its statement is something autoplay does: it drives Sam to return a ball. Its `when` names the exact scenario the bug lives in.

Wrong-style tell (prose creep on an internal test): adjectives/adverbs doing felt work (`gentle`, `harder`), verbs describing a feeling not a result (`lands`, `loft`). State the input and the literal outcome.

**A sweep renames existing tests to the shape.** A new test takes the statement-first shape even when its siblings predate it. The condition-first names already in the suite get renamed by a sweep in its own PR ([[feedback_sweeps_get_their_own_pr]]), rather than copied by the next test.

**Why:** Josh, 2026-06-03 #852: "reasoning, same as the difference between system and user stories." Not one global style; the actor call applied per test. I over-generalised to "flat always" first. Structure rule in `reference_godot_testing_frameworks` (file=surface, func=sentence); this is the name-selection rule on top. Lives in `tests/TESTING.md`.
