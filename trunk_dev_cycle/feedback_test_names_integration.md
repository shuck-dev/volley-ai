---
name: feedback_test_names_integration
description: "FIRES WHEN naming an integration test. An integration test names the player's flow in plain words, starting at the action and ending on what the player gets or sees, with the player implied, articles dropped, and no stated expectation or `when` (test_buy_ball_and_drop_it_on_court, test_let_go_before_paying_and_get_soul_back). It carries only the flow under test: a precondition the test merely sets up (a held key, an owned upgrade, Sam playing alone) is setup and stays out of the name unless pressing it IS the thing tested, and so does the standing condition the whole test class exists for (test_serve_ball_and_see_sam_return_it in test_helping_hand.gd, not its past names test_press_autoplay_key_and_serve_ball and test_serve_ball_with_autoplay_on)."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_names_flat_condition_outcome
  originSessionId: 8f4fd896-bb88-4628-ba4c-a8131cc0567b
---

## Integration tests name the player's flow

**I name the flow the player drives, starting at the action.** The name reads as what the player does, in order, in plain words: `test_buy_ball_and_drop_it_on_court`, `test_buy_two_balls_and_drop_both_on_court`, `test_let_go_before_paying_and_get_soul_back`. Josh, 2026-12-12, on these names:

- **The player is implied.** Every integration test is the player acting, so the name leaves the player out. Josh: "player in name is redundant".
- **Articles drop**, as in every test name ([[feedback_test_names_every_test]]). "Buy ball", not "buy a ball". Josh: "for stuff like this a can drop".
- **The name states no expectation and no `when`.** The checks inside the test carry what should hold. Josh, of a name ending "both stay on court": it "still expects".
- **The flow ends on what the player gets or sees**, which is the thing the test checks ("get soul back"). A name that stops at the action is too short. Josh, 2026-12-27, on PR #1812: "test cases does not explain actual assert test_close_and_reopen_game()". It became `test_reopen_game_and_see_soul_earned_while_closed`. Corrects: on #1812 a code-quality reviewer saw that `test_earn_soul_then_close_and_reopen_game` earned no soul, and proposed `test_close_and_reopen_game`. I took it, reading "states no expectation" too strictly, and the name stopped at the action. My reading, not Josh's words: getting or seeing something is a step in the flow, so it does not break "the name states no expectation". Ending on "both stay on court" is still an expectation about state.

**The name carries only the flow under test.** A precondition the test merely sets up (a held key, an owned upgrade, Sam playing alone) is setup. It stays out of the name unless pressing it IS the thing tested. Josh, 2026-12-21, on PR #1737 in `tests/integration/test_autoplaying.gd`: I named two tests `test_press_autoplay_key_and_serve_ball` and `test_press_autoplay_key_and_return_low_ball`. He said first that the key press should be a helper ("press key is given"). Then he said "name wrong you are not testing pressing the key". They became `test_serve_ball_with_autoplay_on` and `test_serve_low_ball_with_autoplay_on`. `test_press_autoplay_key` kept the key press in its name because it tests the press.

**The class's standing condition is a given too.** The condition the whole test class exists for stays out of every name in that class. In `test_autoplaying.gd` every test ran with autoplay on. Josh, the same day: "autoplay on is the same thing also a given". #1737 settled on `test_press_autoplay_key`, `test_serve_ball` and `test_serve_low_ball`. All three stop at the action. On 2026-12-27 I asked Josh whether to rename them or keep them, and he answered "5 y". My reading: rename them. PR #1817 renames them to end on what the player sees:

- `test_press_autoplay_key` becomes `test_press_autoplay_key_and_see_tag_say_off_then_on`.
- `test_serve_ball` becomes `test_serve_ball_and_see_sam_return_it`.
- `test_serve_low_ball` becomes `test_serve_low_ball_and_see_sam_return_it`.
- `test_open_game` becomes `test_open_game_and_see_autoplay_on`. I added this fourth one.

PR #1908 (feat!: let Sam play alone first) took "autoplay" out of the code and its test names on 2027-01-01 ([[project_player_is_the_hand]]). The file is now `tests/integration/test_helping_hand.gd`. The key test is `test_press_helping_hand_key_and_see_tag_say_on_then_off`, the two serve tests keep their names, and `test_open_game_and_see_autoplay_on` was deleted.
