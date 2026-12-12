---
name: feedback_full_words_no_abbreviations
description: "Variable names, function names, and test names use full words. No abbreviations, and no single-letter names: loop indexes, lambda and arrow parameters and GUT parameter rows included, in any language. A parameter row is `row`. FIRES WHEN writing any variable, parameter, function, or test name AND when reviewing code for naming issues."
parent: feedback_writing_code
type: feedback
originSessionId: bed3f3f3-f3c4-4328-a4ef-01f91f897589
---
I name everything in full words: variables, parameters, functions, and tests. No abbreviations. `friendship_points` not `fp`. `paddle_velocity` not `pv`. `context` not `ctx`. `current_state` not `cur_st`. This applies to names in GDScript and in test descriptions.

Single letters are abbreviations. I give every variable in our own code a full-word name, in any language. That covers loop indexes (`index`, not `i`), lambda and arrow parameters (`ball`, not `b`) and GUT parameter rows. A parameter row is `row` (`row.time_to_contact`). The closed shortlist (`id`, `url`, `ui`, `ms`) holds no single letter. The `code-style` skill (Full words, no abbreviations) carries the rule.

**Why:** Josh, 2026-12-12: "no single letter vars". That day a new unit test named its GUT parameter row `p`, as the `test` skill's example taught, and the day's hook code used `t`, `i`, `c`, `m`, `p` and `n`.
