---
name: feedback_test_logic_not_scenes
description: "Tests target logic in isolation, not scenes, node wiring, or signal plumbing. Scene/node setup in a test fixture can silently diverge from the real scene tree and mask the exact bug the test claims to catch. A node test under tests/node/ is the rare exception, written only when the behaviour cannot be reached as pure logic, because node tests couple to the implementation and make the code harder to change. A bug's reproduction that needs a node is a node test, never an integration test, and it sends input through the action, not a key. An integration test covers a critical path only (a general player flow: a rally, a drag, a purchase), checked whenever one is written, a bug fix's included. I first read the test names in its file, and when the player's actions match one, I change that test instead; a feature edge case such as a throw onto the court from beside it gets none. An integration test asserts its one flow's effect, never that one system leaves an unrelated, loosely coupled system alone; the code path is that evidence. Tests never rely on assets: CI has LFS pointers for art, and a failure from missing art is fixed in the test harness (missing_art_tracker.gd, the Leak gate). Game code a test reaches draws without art: procedurally, or with the draw call guarded on a loaded texture. A step repeated across the tests in a class is a private helper at the bottom of the file, where the method-order check puts private methods (_press_autoplay_key()). One flow may make several checks. I write no test for an action with no effect, integration or unit (dropping a bought ball back on the shop). A test checks the effect of an action."
metadata:
  parent: feedback_test_behaviour
  node_type: memory
  type: feedback
originSessionId: current
---

I test logic, not scenes. A test constructs the objects under test directly (`Script.new()`,
plain data, a manager instance) and drives them with real inputs; it does not build out a
scene subtree, wire nodes together, or lean on Godot's node lifecycle to prove behaviour.

**Why:** on the Ball Kit branch, a `grab_from_kit` test used a hand-built fixture where
`BallReconciler` had already spawned a live `Ball` for the kit item before `add_to_kit` ran
(an artifact of `_manager.take()` triggering STORED-item reconciliation before the placement
moved to IN_KIT). The test's own setup masked the real bug: in the actual scene tree, a Kit
item has no live body at all, and `grab_from_kit` crashed reaching for one. The test was green
against wiring that didn't match production, so it caught nothing. Building the scene subtree
made the fixture a second implementation to keep in sync with the first, and the two drifted.

**How to apply:**
- Prefer calling the method or manager directly over instancing a scene and routing through
  node signals to reach it. If the behaviour under test is "does `BallManager.add_to_kit`
  transition placement correctly," construct the manager and call it; do not build a `KitSlot`,
  put it in a tree, and click it.
- Signal-wiring itself (does pressing X connect to Y) is wiring, not logic; per the `test` skill's
  existing "cut on sight: wiring / plumbing," it does not earn a test on its own.
- If building the fixture requires more setup than the logic under test, that is the tell to
  stop and find the narrower unit to call directly instead.

Origin: Josh 2026-08-12, mid Ball Kit review: "lets add a testing rule, we only test logic, no
scenes, no nodes, no wiring, too complex for very little benefit."

**2026-08-13 enforcement pass:** the rule above was written but not yet carried out repo-wide.
Deleted all 39 node-wiring `tests/unit/**` files (any test instantiating a `Node`, using
`add_child_autofree`, or reaching for a `tests/stubs/*` fixture), leaving only pure-logic tests
(math, `RefCounted` save-dict round-trips, static parsing). Removed the now-orphaned stub files
and the whole `addons/coverage/` tool plus its CI gate (a 50% line-coverage target that pure-logic
tests alone can no longer reach, and that no longer means anything once "coverage" isn't the goal).
Rewrote `tests/TESTING.md` to state the policy as project doc, not just memory: unit = pure logic
only; integration = core loops driven through *simulated real user input* (mouse events via
`Input.parse_input_event`/viewport), not direct calls like `_drag.attempt_release(...)` or
`_manager.take(...)`, because a direct call proves the handler works but not that input wiring
reaches it. That integration-side requirement is tracked as Linear SH-577
("Simulate real input for drag tests") and is the specific issue this session's work maps to;
the existing `tests/integration/**` suite still uses direct calls today and has not yet been
converted, SH-577 is that conversion. See [[feedback_only_write_tests_when_asked]] for the
adjacent rule from the same session (don't write tests unprompted).

**A node test is the rare exception, written only when the behaviour needs a node.** A test under
`tests/node/` (a node, autoload or scene-backed test) couples to the implementation. It makes the
code harder to change. Pure logic gets unit tests. A critical path gets an integration test. New
coverage goes to one of those two. I write a node test only when the behaviour cannot be reached as
pure logic and exists only once nodes interact, such as a split goop merging through a physics
contact. Logic tangled with a node gets lifted into a pure function first. When I do write a node
test, I audit its fixture for drift: does it reach the state production reaches, or a shortcut
state that looks similar. A missing node test is never a review finding. When a reviewer asks
for one, I answer with this rule. Josh, 2026-12-15, on PR #1632, which added `tests/node/ball/test_ball.gd` and
`tests/node/upgrades/test_upgrade_manager.gd` and widened
`tests/node/court/test_tier_reward_handler.gd`: "node tests should only be used when really needed
we dont want to make impl harder".

**Integration tests cover critical paths only, so their count stays small.** A critical path is
a general flow the player runs (a rally, a drag, a purchase), and an integration test drives one
through real input. A feature's edge cases (the Kit hidden at zero slots, balls past capacity, a
throw onto the court from beside it) go in pure-logic unit tests when the logic lifts out, or
ride on the critical path that already covers the feature. The check fires whenever an
integration test is written, by me as author as much as by a reviewer, in a bug fix as much as in
a feature. Before I write one, I name the critical path it covers and read the test names already in
its file. When the player's actions match one, I change that test's setup and checks instead. A name
that swaps only which ball, key or place is used is the sign. If I can name only a feature's
edge case, then I write no integration test. When a reviewer proposes one for an edge case, I
answer with the lift or with the critical path that covers it. Josh, 2026-12-06, when a
test-coverage reviewer suggested two Kit integration tests on #1373: "integration tests are for
general flows only so it keeps them small number". Josh, 2026-12-16: "we test critical path in
integration tests, the flick is not that". Corrects: on PR #1641 (thrown balls join the rally) I
wrote and kept `test_throw_ball_onto_court_from_outside_it`, a hard mouse flick from beside the
court, in a bug fix. The rule had fired only on a reviewer's proposal, and the player-action check
below passed because a throw is a player action. The test came out in volley a31f06da. Josh,
2026-12-23, on PR #1785: "not flow test_press_middle_hopper_ball_and_drop_it_on_court". Corrects: I
added that test beside `test_take_ball_from_hopper_and_drop_it_on_court` without listing the file's
flows, and declined the test-coverage reviewer's suggestion to fold it in, "so that each says one
thing". I deleted it, and the existing test now loads three balls and takes the middle one. Josh,
2026-12-27, on PR #1811: "this is a fringe test case func test_buy_volley_counter_mid_rally() -> void:".
Corrects: the bug was a volley counter bought mid-rally, and I wrote an integration test of that exact
moment, which a code-quality reviewer passed. I removed it, and the rally test took the counter's
reset. Why the rule did not fire is my reading, not Josh's words: the test reproduced the bug, and
that felt like reason enough. A bug's reproduction is not a critical path. When I told Josh that
nothing now tested the moment of purchase, he answered, 2026-12-27: "unit tests count too". My reading
of that: a fringe bug gets a unit test when its rule lifts out into a pure function, and no
integration test. On #1811 the counter's rule became `VolleyCounter.next_shown_count`, with unit tests for
volleys before the purchase and for the reset. When the bug needs a node to show, its reproduction becomes
a node test. Josh, 2026-12-28, on PR #1824 (fix: let the player take over from autoplay): "not flow
test_press_up_and_see_sam_rise_with_autoplay_off(", then "can it be reduced to node test?". Corrects: I
wrote the reproduction as an integration test. It became the node test
`test_player_takes_over_once_when_steering_while_input_is_blocked`. When to choose the node test is my
reading, not Josh's words.

**A node test sends input through the action, not a key.** The test above runs over both input actions,
`paddle_up` and `paddle_down`, with `Input.action_press(action)`. Josh, 2026-12-28, on a version tied to
the W key: "make more input generic". The action in place of the key is my reading.

**An integration test drives a flow a player triggers.** Before I write one, I name the player
action that starts the flow. Wiring that only a developer reaches is not a player flow. A dev-only
save clear, checked by emitting `save_cleared` by hand, is that kind of wiring. Pure logic it calls in game code gets unit tests. The
dev tooling itself, under `scripts/dev/`, gets none ([[feedback_only_write_tests_when_asked]]), and other
wiring that is neither a player flow nor pure logic stays untested. When a reviewer flags wiring as
untested, I weigh the finding against these test rules before I add a test. Josh, 2026-12-08, on
`test_a_cleared_save_is_given_the_starting_ball_again`: "this is not a player flow". A reviewer had
flagged the wiring as untested, and I added the test without weighing it against these rules.

**An integration test asserts its one flow's effect.** I check what the flow does: the ball lands
on the court, soul is spent. I leave out a negative cross-system check, a claim that one system
leaves an unrelated system alone. The two systems are loosely coupled. Such a check passes whether
or not the code that keeps them apart works. It proves little. Where an acceptance criterion
says one input leaves another system untouched, the evidence is the code path, not an integration
test that correlates the two. On PR #1759 (drag Sam by touch) that path is the press area yielding
to a pickable ball grab. Josh, 2026-12-21: "ball drag should be a sep test", then "the coriation
between ball and sam is weak delete". Corrects: on PR #1759 I wrote `test_finger_drag_ball_off_sam`,
which put a ball on Sam, touch-dragged it to the court, and asserted the ball landed and Sam's
height held. A mutation check showed the Sam assertion passed with Sam's give-way removed, because
the drag lasted one frame. The test proved only the ball carry, which
`test_touch_drag_carries_ball_to_court` already covers, and it was deleted.

**A step repeated across the tests in a class is a private helper at the bottom of the file.** I move the step into one private method and call it from each test, so each body reads as its flow. The helper sits below every test, where the method-order check (`.ci/gdscript/check_method_order.py`) puts private methods after public ones. On PR #1737 the key press moved into `_press_autoplay_key()` at the end of `test_autoplaying.gd`.

**One flow makes several checks.** An integration test checks what it needs to along its one flow. I keep those checks in that one test, rather than splitting the flow into one claim per test.

**I write no test for an action with no effect.** Dropping a bought ball back on the shop has no effect, so it gets neither an integration nor a unit test. A test checks the effect of an action: a ball lands on the court, soul is spent, an upgrade unlocks. Josh, 2026-12-12, of a test dropping a bought ball back on the shop: "not a flow we expect to do anything". I first moved that check into a unit test. Later that day he replaced that home: "actually these paths dont need tests".

**An integration test covers the flow it names, and stops there.** A step that is not part of the
player's action gets its own test, and a name joining two actions with "and" is the sign to check.
`test_buy_ball_and_drop_it_on_court` and `test_tap_opens_and_closes_shop` pass that check, because
their steps belong to one flow. Closing the board is not part of
buying an upgrade, so each is a separate test. Josh, 2026-12-23, on PR #1774: "this flow is wrong,
closing it not a part of buying an upgrade test_tap_buys_upgrade_and_closes_board(". Corrects: that
test, now split into `test_tap_buys_upgrade` and `test_tap_opens_and_closes_upgrade_board`.

**Tests never rely on assets.** CI checks out without Git LFS, so every art file there is a
pointer. When a test fails only because its art is missing, I fix it in the test harness:
`tests/hooks/missing_art_tracker.gd`, and the Leak gate in `.github/workflows/test.yml` and
`.ci/run_gut.sh`. CI keeps checking out without LFS, and every scene stays under test. Josh,
2026-12-09: "test dont rely on assets ever". A theme `.tres` that referenced PNGs had failed whole
in CI. The fix forgives a `.tres` or `.tscn` whose load failed only because the art it references
is an LFS pointer.

**Game code a test reaches draws without art.** The same rule holds at write time in game code. A
`_draw` that paints a texture paints an LFS pointer in CI. The draw call errors there and fails
Tests, since the harness forgives only a failed load. So a node that runs under tests draws its
shapes procedurally, or guards the draw call on a loaded texture. Corrects: volley #1638's soul
sign drew its pen tip with `draw_texture_rect` from a `glow_texture` export (`glow.png`). Tests
went red in CI until 60018197 drew the sign without art (2026-12-15).
