---
name: feedback_test_logic_not_scenes
description: "Tests target logic in isolation, not scenes, node wiring, or signal plumbing. Scene/node setup in a test fixture can silently diverge from the real scene tree and mask the exact bug the test claims to catch."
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
- When a test must touch the scene tree (the behaviour only exists once nodes interact, e.g. a
  drag gesture crossing two screen-space Controls), treat that as a deliberate, rare exception,
  not a template, and audit the fixture for exactly this kind of drift: does the fixture reach
  the same state production reaches, or a shortcut state that happens to look similar.
- If building the fixture requires more setup than the logic under test, that is the tell to
  stop and find the narrower unit to call directly instead.

Origin: Josh 2026-08-12, mid Ball Kit review: "lets add a testing rule, we only test logic, no
scenes, no nodes, no wiring, too complex for very little benefit."
