---
name: feedback_writing_code
description: "Branch: habits at the moment of writing code or config: spacing, comments checked as I write them, config edited as text, temporary files named with zz, the bug bot fixed in its flow. Descend here before editing a source or config file, or a bug bot prompt; the full rules live in the code-style and code-comments skills."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Habits that fire while I write, not after. The rules themselves live in the code-style and code-comments skills, and they hold in volley-ai's scripts, hooks and plugins as in volley. These leaves are about applying them in the moment. Its leaves:

- [[feedback_err_on_more_space]]: when spacing code, err on more blank lines.
- [[feedback_full_words_no_abbreviations]]: names use full words, no abbreviations, single letters included, and a calculation is named for the calculation, not the thing it models, with its packed data and formula terms read through named parts.
- [[feedback_state_performance_cost]]: when an architecture or implementation decision moves work between CPU and GPU, adds a per-frame loop, or adds a shader, I state and track its performance cost, measured or estimated rather than "negligible", in the PR notes and verification where it matters.
- [[feedback_checks_and_limits]]: the checks, hooks and limits on my code: a tripped limit names its cause, the comment check fires as I write, a wrong hook gets fixed, and checks run through lefthook.
- [[feedback_files_i_create]]: the files I create, edit and remove: temporary files carry zz, copied files come out by name, scripts read once, and config is edited as text.
- [[feedback_bug_bot_flow_recovers_by_itself]]: when the bug bot gets something wrong in a run, I fix its flow, not its prompt, and the flow recovers by itself through fallbacks.
