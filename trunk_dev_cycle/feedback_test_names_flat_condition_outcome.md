---
name: feedback_test_names_flat_condition_outcome
description: "FIRES WHEN naming, renaming or reviewing the name of any test, in any language and in either repo (GUT, Python, shell hook tests, JavaScript plugin tests). A unit test and an integration test take different name shapes. Index: the rules for every test name, the integration shape and the unit shape live in its three leaves."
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
- **Integration test, a flow the player drives:** I name the flow in plain words ([[feedback_test_names_integration]]). The SAME physics fact named at the ball/gameplay layer belongs to a player's flow. At the `CourtPhysics` return-value layer it gets input-and-result. The layer the test sits at decides, not the underlying fact.

Its leaves:

- [[feedback_test_names_every_test]]: every test in every language takes this scheme, string labels included, and a name that does not work gets a full rename or its test is deleted. Every test name, unit, node or integration, is literal, reads as a plain sentence, says the exact relation with a number only when that number is the behaviour, and keeps only the words that carry meaning.
- [[feedback_test_names_integration]]: an integration test names the player's flow, starting at the action and ending on what the player gets or sees, and carries only the flow under test.
- [[feedback_test_names_unit]]: a unit test leads with its statement, names the object under test in the game's own words, and claims no more than it sets up. A sweep renames existing tests to the shape.

The integration rules that are not about naming (a repeated step as a private helper, one flow with several checks, no test for an action with no effect) live in [[feedback_test_logic_not_scenes]].

**Why:** Josh, 2026-06-03 #852: "reasoning, same as the difference between system and user stories." Not one global style; the actor call applied per test. I over-generalised to "flat always" first, and again to "statement first for all" on 2026-12-12. Structure rule in `reference_godot_testing_frameworks` (file=surface, func=sentence); this is the name-selection rule on top. Lives in `tests/TESTING.md`.
