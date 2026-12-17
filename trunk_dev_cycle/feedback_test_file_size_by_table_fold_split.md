---
name: feedback_test_file_size_by_table_fold_split
description: "FIRES WHEN a GUT test file nears gdlint's max-public-methods 20 cap. The cap is the guard on test file size; I shrink the file in order: table one-rule cases into a named_parameters test, fold functions only ever called together (and their tests), and split the class only when it holds two concerns. A class's tests split by concern go in test_<class_snake>.<concern>.gd files."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_behaviour
---

gdlint's `max-public-methods: 20` is the guard on test file size. When a test file nears it, I treat that as the signal the file or the code under it wants reshaping ([[feedback_a_tripped_limit_names_its_cause]]), and I keep every case a single behaviour in a flat file. I shrink it in this order:

1. **Table the cases that are one rule over a table of inputs.** They become one parameterized test built with GUT's `ParameterFactory.named_parameters`, so each row, named `row`, reads by column name (`row.time_to_contact`). A row may carry a short trailing comment naming the case it proves (`["ball", "ball_1x", false],  # digits followed by a letter`), since a row has no name of its own and the comment is its name (the `code-comments` skill, Tests follow the same rule).
2. **Fold functions that are only ever called together into one**, and fold their tests with them.
3. **Split the class only when it genuinely holds two concerns**, one test file per class. When I split a class's tests by concern, each split file is named `test_<class_snake>.<concern>.gd` (`test_ball_manager.feeder_loading.gd`). Everything before the dot is the class under test.

The cap stays the guard because each test function stays one case in one top-level file; an inner `GutTest` class would add room by hiding the count from the lint.

**Why:** I hit the cap on `test_paddle_swing_math.gd` and merged pairs of cases into two-assert tests to fit under it. Josh: "how did you pass function cap?", then "im worried of test files getting too big". Inner classes were weighed and rejected because they remove the size guard. Folding three timing helpers into `anticipated_speed_scale` and tabling the cases took the file from 20 test functions to 5 (PR #1391). On `use_parameters`, Josh confirmed it is the GUT way and asked for `named_parameters`. (2026-12-06)

**Why the dotted name:** Josh, 2026-12-10: "if we are breaking up tests should we not do name.thing.gd". A name like `test_ball_feeder_loading.gd` misreads as a test of a "ball feeder" when it tests `BallManager`. Dotted names sort a class's test files together. GUT still discovers them because it collects any file that begins with `test_` and ends with `.gd` (`addons/gut/gut.gd:980`).

**Why the row comment:** Josh, 2026-12-13, pasting the `test_ball_key.gd` rows with their trailing comments: "i think these are useful". It replaced the same day's rule that a row comment only gives a derivation.

The operational form is in the `test` skill; the contributor-facing form is `tests/TESTING.md` in the volley repo.
