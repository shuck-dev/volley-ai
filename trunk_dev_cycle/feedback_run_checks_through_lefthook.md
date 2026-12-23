---
name: feedback_run_checks_through_lefthook
description: "I run the repo's checks through the standard lefthook hooks (`lefthook run pre-commit`, or one command within it), never my own invocation of a `.ci/` script with my own file list. Lefthook carries the real globs and exclusions (addons/, build/, docs/private/). FIRES when I am about to run a check, lint or formatter by hand."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

I run the repo's checks through the standard lefthook hooks. `lefthook run pre-commit` checks the staged files. One command over the whole repo is `lefthook run pre-commit --command comment-sentences --all-files`, and one file is `--file <path>`. Each keeps the command's globs and exclusions (`addons/`, `build/`, `docs/private/`), the same ones CI applies. `./.ci/run_gut.sh` is the suite runner lefthook itself calls, and I run it directly. In volley I run both with `XDG_DATA_HOME` set to an existing scratch folder until "Tests Leak Shared State" is fixed. The `commits` skill (Hooks) holds the rule.

**Why:** 2026-12-13, on the test-comment checks sweep, I ran `.ci/check_comments.py $(git ls-files '*.gd')`. My file list swept in the third-party `addons/gut` files that lefthook and CI exclude. I got a wall of false findings and a non-zero exit, and I reported a check failure that was not one. The lefthook run of the same command over every file passes clean. Josh: "thats fine just note to run standard lefthook instead of custom".
