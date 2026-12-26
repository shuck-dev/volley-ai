---
name: feedback_full_words_no_abbreviations
description: "Variable names, function names, and test names use full words. No abbreviations, and no single-letter names: loop indexes, lambda and arrow parameters and GUT parameter rows included, in any language. A parameter row is `row`. Code that calculates or predicts is named for the calculation (FlightPrediction, not BallFlight), and its tests say what they predict. Maths reads through named parts: packed data through named accessors, each formula term named. FIRES WHEN writing any variable, parameter, function, or test name AND when reviewing code for naming issues."
parent: feedback_writing_code
node_type: memory
type: feedback
originSessionId: bed3f3f3-f3c4-4328-a4ef-01f91f897589
---
I name everything in full words: variables, parameters, functions, and tests. No abbreviations. `friendship_points` not `fp`. `paddle_velocity` not `pv`. `context` not `ctx`. `current_state` not `cur_st`. This applies to names in GDScript and in test descriptions.

Single letters are abbreviations. I give every variable in our own code a full-word name, in any language. That covers loop indexes (`index`, not `i`), lambda and arrow parameters (`ball`, not `b`) and GUT parameter rows. A parameter row is `row` (`row.time_to_contact`). The closed shortlist (`id`, `url`, `ui`, `ms`) holds no single letter. The `code-style` skill (Full words, no abbreviations) carries the rule.

**Why:** Josh, 2026-12-12: "no single letter vars". That day a new unit test named its GUT parameter row `p`, as the `test` skill's example taught, and the day's hook code used `t`, `i`, `c`, `m`, `p` and `n`.

A full-word name also says what the thing is. I name code that calculates or predicts something for the calculation (prediction, estimate, plan), not for the thing it models, and its tests say what they predict. A reader never mistakes a model for the live object. The `code-style` skill (A calculation is named for the calculation) carries the rule.

**Why:** Josh, 2026-12-17, on PR #1649: "for the test flight it is not clear these are calculations not flights". `BallFlight` and `test_flight_arrives_...` computed where a ball would arrive but read as a ball in flight. They became `FlightPrediction` and `test_predicts_arrival_...`.

Maths reads through named parts, in GDScript and shaders alike. I read packed data (a transform, a matrix, a colour) through named accessors such as `flight_start(flight)`, name each term of a formula for what it is (`start_weight`, `drift_weight`, `catcher_weight`), and state any merged or simplified term in a comment. The `code-style` skill (Maths reads through named parts) carries the rule.

**Why:** Josh, 2026-12-18, on PR #1663: "remember that rule". The first `flight_point` in `soul_mote_flight.gdshaderinc` was correct, but its anonymous products over `flight[0].xy` and `flight[1].xy` left the reader to rediscover the packing, the weights and the merged middle term.
