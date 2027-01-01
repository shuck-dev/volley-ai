---
name: feedback_checks_and_limits
description: "Branch: how I work with the checks and limits on my code. A tripped limit names its cause, the comment check fires as I write, a wrong hook gets fixed in the same turn, and checks run through lefthook. Descend here when a check, hook or limit fires on my work, before I run the repo's checks, or when I place a new file in a folder."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

How I meet the checks, hooks and limits that guard the code. Descend here when a check, hook or limit fires on my work, before I run the repo's checks, or when I place a new file in a folder. Its leaves:

- [[feedback_a_tripped_limit_names_its_cause]]: when a limit trips (a lint cap, a length cap, a check failing in CI but not locally), I name its cause and any greater problem under it, and fix that now or point it at an issue, rather than squeezing under the limit. The 400-line file cap covers Python and GDScript, tests included.
- [[feedback_folder_splits_from_3_files]]: in volley a folder can split from 3 cohesive files, and 10 direct files is its hard limit; between them the split is my judgement call. A split that a feature needs goes in its own chore PR first.
- [[feedback_comment_check_fires_at_write_time]]: check the comment rule as each comment is written.
- [[feedback_fix_overzealous_hooks]]: on a hook's first wrong block or warning, I state the misfire in one line and send the fix to the hook and its tests in the same turn, never an explanation in chat. A guard catches the important, recognisable cases and leans soft.
- [[feedback_run_checks_through_lefthook]]: I run the repo's checks through the standard lefthook hooks, which carry the real globs and exclusions, never a `.ci/` script with my own file list.
