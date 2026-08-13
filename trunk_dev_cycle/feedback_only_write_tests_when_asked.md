---
name: feedback_only_write_tests_when_asked
description: "Don't add test coverage proactively; write tests only when the user explicitly asks or it's the stated deliverable."
metadata:
  parent: feedback_test_behaviour
  node_type: memory
  type: feedback
originSessionId: current
---

Don't write tests as an unrequested side effect of other work (a bugfix, a refactor, a feature).
Write tests when the user asks for them, or when writing tests is itself the task.

**Why:** Stated directly during the 2026-08-13 test-suite rework, while trimming `tests/unit/`
down to pure-logic-only coverage per [[feedback_test_logic_not_scenes]] and rewriting
`tests/TESTING.md` to say the same thing as project policy, not just a one-off preference for
that session.

**How to apply:** Before adding a new test file or test function as part of a code change, check
whether the user asked for test coverage. If not, don't add it unprompted, even if the change
looks like it "should" have a test by habit. In Volley specifically this is now written project
policy in `tests/TESTING.md` under "Only write tests when asked."
