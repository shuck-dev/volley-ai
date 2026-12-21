---
name: feedback_writing_code
description: "Branch: habits at the moment of writing code or config: spacing, comments checked as I write them, config edited as text, temporary files named with zz. Descend here before editing a source or config file; the full rules live in the code-style and code-comments skills."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Habits that fire while I write, not after. The rules themselves live in the code-style and code-comments skills, and they hold in volley-ai's scripts, hooks and plugins as in volley. These leaves are about applying them in the moment. Its leaves:

- [[feedback_a_tripped_limit_names_its_cause]]: when a limit trips (a lint cap, a length cap, a check failing in CI but not locally), I name its cause and any greater problem under it, and fix that now or point it at an issue, rather than squeezing under the limit. The 400-line file cap covers Python and GDScript, tests included.
- [[feedback_err_on_more_space]]: when spacing code, err on more blank lines.
- [[feedback_comment_check_fires_at_write_time]]: check the comment rule as each comment is written.
- [[feedback_edit_config_as_text]]: change a checked-in config by editing its text, never by re-serialising it.
- [[feedback_full_words_no_abbreviations]]: names use full words, no abbreviations, single letters included, and a calculation is named for the calculation, not the thing it models, with its packed data and formula terms read through named parts.
- [[feedback_fix_overzealous_hooks]]: on a hook's first wrong block or warning, I state the misfire in one line and send the fix to the hook and its tests in the same turn, never an explanation in chat. A guard catches the important, recognisable cases and leans soft.
- [[feedback_remove_exactly_what_i_added]]: files I copied into a repo come out by name, never by their parent directory, with `git status` straight after.
- [[feedback_scripts_read_once]]: I write every script so someone new to it can read it once and say what it does, and every script review asks that question.
- [[feedback_state_performance_cost]]: when an architecture or implementation decision moves work between CPU and GPU, adds a per-frame loop, or adds a shader, I state and track its performance cost, measured or estimated rather than "negligible", in the PR notes and verification where it matters.
- [[feedback_run_checks_through_lefthook]]: I run the repo's checks through the standard lefthook hooks, which carry the real globs and exclusions, never a `.ci/` script with my own file list.
- [[feedback_temporary_files_carry_zz]]: every temporary file I or a minion create, not meant to be committed, carries `zz` in its filename, so an `rm` of only zz files runs without a prompt. A scratch folder's name starts with `zz`, and it goes with a lone `rm -r`.
