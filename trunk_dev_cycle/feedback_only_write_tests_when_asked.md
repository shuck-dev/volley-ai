---
name: feedback_only_write_tests_when_asked
description: "Pure logic ships with tests: up to a normal, an edge and an exceptional case per piece of logic, a ceiling not a quota; a test restating half of another case is cut. Layout maths (where things are drawn, which thing a press lands on) gets the basic cases only, with none for pixel edges, near misses, clamps or the empty case. Everything else gets tests only when Josh asks or it is the stated deliverable. Tests cover game code only: dev-only tooling under `scripts/dev/` (the capture tool, the layout probe, the dev panel) gets no unit or integration tests, its pure logic included."
metadata:
  parent: feedback_test_behaviour
  node_type: memory
  type: feedback
originSessionId: current
---

**Pure logic ships with its tests.** When a change adds or reshapes pure logic (a static or `RefCounted` function, no node, no autoload), I write its cases with it: usually a normal, an edge, and an exceptional one per piece of logic. Logic tangled with an autoload gets its arithmetic lifted into a pure function first. Josh, 2026-12-02, on #1313: "for pure logic we want to add testing, usually a normal, edge, and exceptional per logic".

The three cases are a ceiling, not a quota. I write the cases the logic has: where it has no real edge or exceptional input, its tests stop at the cases it has. A test that restates half of another case is cut. Josh, 2026-12-08, on `tests/unit/shop/test_shop_shelf_sellable.gd`, where two of four tests split the mixed case in halves: "is that not just two tests repeated?".

**Layout maths gets the basic cases only.** Layout maths is where things are drawn and which thing a press lands on. Its unit test file holds cases such as pressing a ball and pressing a ball in the second tube. Pixel edges, near misses, clamps and the empty case get no test, even one that alone catches a mistake ([[feedback_tests_are_antagonistic_to_themselves]]). I answer a reviewer who asks for one with this rule. Josh, 2026-12-23, on PR #1785: "for layout cover basic cases only", then "not needed test_press_on_empty_hopper_picks_no_ball". Corrects: `tests/unit/court/test_hopper_layout.gd` grew to seven cases, with presses near a ball's top, bottom and right edges, because I took each test-coverage suggestion that named a mistake no other case caught. It now holds two: the middle ball of the first tube and the bottom ball of the second.

**Tests cover game code only.** Dev-only tooling, anything under `scripts/dev/` (the layout capture tool, the layout probe, the dev panel), gets no unit or integration tests, its pure logic included. A missing test there is not a gap, and a reviewer finding one is answered with this rule. Josh, 2026-12-09: "no dev tests".

Outside pure logic: don't write tests as an unrequested side effect of other work (a bugfix, a refactor, a feature).
Write tests when the user asks for them, or when writing tests is itself the task.

**Why:** Stated directly during the 2026-08-13 test-suite rework, while trimming `tests/unit/`
down to pure-logic-only coverage per [[feedback_test_logic_not_scenes]] and rewriting
`tests/TESTING.md` to say the same thing as project policy, not just a one-off preference for
that session.

**How to apply:** Before adding a new test file or test function as part of a code change, check
whether the user asked for test coverage. If not, don't add it unprompted, even if the change
looks like it "should" have a test by habit. In Volley specifically this is now written project
policy in `tests/TESTING.md` under "Pure logic gets tests with the change".
