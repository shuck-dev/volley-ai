---
name: feedback_test_file_size_by_table_fold_split
description: "FIRES WHEN writing a use_parameters table, or when a GUT test file nears gdlint's max-public-methods 20 cap. A table is for one calculation over several values, and in unit tests a function that returns `true` or `false` gets one plain test per behaviour, not one per row. The cap is the guard on test file size; I shrink the file in order: table one calculation's cases into a named_parameters test, fold functions only ever called together (and their tests), and split the class only when it holds two concerns. A class's tests split by concern go in test_<class_snake>.<concern>.gd files."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_test_behaviour
  verified: 2026-12-26
---

gdlint's `max-public-methods: 20` is the guard on test file size. When a test file nears it, I treat that as the signal the file or the code under it wants reshaping ([[feedback_a_tripped_limit_names_its_cause]]), and I keep every case a single behaviour in a flat file. I shrink it in this order:

1. **Table one calculation over several values.** The cases become one parameterized test built with GUT's `ParameterFactory.named_parameters`, so each row, named `row`, reads by column name (`row.time_to_contact`). The test's name is true of every row, as in `test_depth_runs_from_zero_on_floor_to_one_at_rest_point`. In unit tests, a function that returns `true` or `false` gets one plain test per behaviour, each named for its behaviour and its answer (`test_temporary_ball_is_not_fetchable`). Rows that prove the same behaviour at different numbers become one test, not one each. An integration test follows its flow instead ([[feedback_test_logic_not_scenes]]). A row may carry a short trailing comment naming the case it proves (`[0.75, 3, 4.0, 1.0],  # one wind-up away, so start at normal speed`), since a row has no name of its own and the comment is its name (the `test` skill, First, one calculation over several values becomes one table).
2. **Fold functions that are only ever called together into one**, and fold their tests with them.
3. **Split the class only when it genuinely holds two concerns**, one test file per class. When I split a class's tests by concern, each split file is named `test_<class_snake>.<concern>.gd` (`test_ball_manager.feeder_loading.gd`). Everything before the dot is the class under test.

The cap stays the guard because each test function stays one case in one top-level file; an inner `GutTest` class would add room by hiding the count from the lint.

**Why:** I hit the cap on `test_paddle_swing_math.gd` and merged pairs of cases into two-assert tests to fit under it. Josh: "how did you pass function cap?", then "im worried of test files getting too big". Inner classes were weighed and rejected because they remove the size guard. Folding three timing helpers into `anticipated_speed_scale` and tabling the cases took the file from 20 test functions to 5 (PR #1391). On `use_parameters`, Josh confirmed it is the GUT way and asked for `named_parameters`. (2026-12-06)

**Why a function that returns `true` or `false` gets plain tests:** on PR #1780 I tabled true and false rows under one name, so the name was false for half of its rows. Josh, 2026-12-23, asked "what is the param for it too?" of the stack test, then pasted `test_dog_catches_ball_when_in_air_at_mouth`. I split both, and the fetch test beside them, into tests such as `test_ball_resting_high_above_drop_point_is_on_stack` and `test_ball_out_of_reach_is_not_caught`.

**Why I name the function by what it returns:** the testing guide's draft in PR #1794 said "A yes or no rule gets one plain test per behaviour". Josh, 2026-12-26: "saying yes or no rule is unclear".

**Why one test per behaviour, not per row:** PR #1787 split the paddle AI reach tables into one test per row, with names such as `test_paddle_at_full_speed_cannot_reach_target_300_pixels_away_in_0_5_seconds`. Josh, 2026-12-26: "paddle ai reach tests are too specific". My reading, not his words: a unit test names and proves a behaviour, not a measured point. `test_paddle_moving_away_reaches_target_with_time_to_reverse`, from the same split, names a behaviour. The name side is in [[feedback_test_names_every_test]].

**Why the dotted name:** Josh, 2026-12-10: "if we are breaking up tests should we not do name.thing.gd". A name like `test_ball_feeder_loading.gd` misreads as a test of a "ball feeder" when it tests `BallManager`. Dotted names sort a class's test files together. GUT still discovers them because it collects any file that begins with `test_` and ends with `.gd` (`addons/gut/gut.gd:980`).

**Why the row comment:** Josh, 2026-12-13, pasting the `test_ball_key.gd` rows with their trailing comments: "i think these are useful". It replaced the same day's rule that a row comment only gives a derivation.

The operational form is in the `test` skill (Keep the file under the method cap); the contributor-facing form is `tests/TESTING.md` in the volley repo.
