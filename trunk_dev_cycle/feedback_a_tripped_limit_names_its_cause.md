---
name: feedback_a_tripped_limit_names_its_cause
description: "A limit tripping is a signal about a cause. Before the minimal fix I name what caused it and whether a greater problem sits under it. I fix that now when it is in reach, or point it at an issue for later. Squeezing under the limit is the symptom fix. The 400-line file cap covers Python as well as GDScript, tests included. A folder can split from 3 cohesive files, and 10 direct files is its hard limit. FIRES WHEN a lint cap trips (max-returns, max-file-lines, max-public-methods), WHEN a .gd or .py file nears 400 lines, WHEN I decide whether files need a subfolder, WHEN a length cap on an issue or comment trips, WHEN CI fails a check that passed locally, and WHEN a limit trips in code where I declined a reviewer's structural suggestion."
metadata:
  parent: feedback_checks_and_limits
  node_type: memory
  type: feedback
  verified: 2026-12-26
---

**A limit tripping tells me about a cause.** A limit is a lint cap such as `max-returns`, `max-file-lines` or `max-public-methods`, a length cap on an issue or a comment, or a check that fails in CI but passed locally. Before the minimal fix, I name what caused the trip and whether a greater problem sits under it. When that problem is in reach, I fix it now, in the same PR ([[feedback_refactor_as_you_go]]). When it is out of reach, I point it at an issue for later. Squeezing under the limit is the symptom fix. Josh, 2026-12-17: "make sure when you hit a limit that you dont just fix it but think about what caused it and whether there is a greater problem that could be fixed now or later".

**The 400-line file cap covers Python as well as GDScript, tests included, in volley and volley-ai.** I split a file at the cap on a responsibility, so each new file holds one job. Josh, 2026-12-21: "400 limit should apply to py too". Corrects: I let `hooks/git-guards.py` grow to 563 lines and `hooks/command-rules.py` to 981.

**A folder can split from 3 files, and 10 is the hard limit.** In volley, a folder holds at most 10 direct files. Below that, I can move files into a subfolder as soon as 3 cohesive files share a subject. Between 3 and 10 the move is my judgement call: I make it when the files share a clear subject, such as mirroring a `scripts/` folder. `CODE_STYLE.md` (Folder layout) holds both numbers. Josh, 2026-12-27: "the rule is soft move can occur on 3 while hard limit is 10". Corrects: I told Josh that three interface tests in `tests/unit/components` did not need a `tests/unit/hud` folder because the folder held 6 files, as if 10 were the trigger for a split.

**A structural suggestion I declined comes back when a limit trips in the same code.** A reviewer's split or extraction that I turned down is open again once that code hits a cap. I re-weigh it before any other fix, because the trip is new evidence for it.

The test-file method cap is one instance, with its own order of fixes: [[feedback_test_file_size_by_table_fold_split]].

**Why:** three symptom fixes on PR #1649 (SH-714 slice 1), all on 2026-12-17.

- `predict_path_arrival` tripped gdlint's `max-returns`, and I added a helper to get back under 6. The cause was the function: 60 lines, 9 parameters and two modes. Juniper had flagged it for a split, and I had declined.
- I packed `ball_tracker.gd` to exactly 400 lines, the `max-file-lines` cap, without asking why it already sat at 395. The greater problem is SH-730 (Ball Tracker Rethink).
- CI caught the `max-returns` error that my local pre-commit missed, because local gdtoolkit was 4.5.0 against CI's pinned 4.8.0. I upgraded the local install. The cause is that nothing checks local tool versions against `requirements-lint.txt`.

The operational form is in the `code-style` skill (A tripped limit names a cause) and the `battle` skill (step 3).
