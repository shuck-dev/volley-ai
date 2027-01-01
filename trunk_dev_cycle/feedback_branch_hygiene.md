---
name: feedback_branch_hygiene
description: "Branch: keeping branches and commits clean from cut to merge. Every branch cut from origin/main, bug bot work on ci/ branches, reading the PR's own branch, volley-ai's commits to main, Josh's merge words, the sign-off, and stripping debug logs. Descend here before cutting a branch, committing, or acting on a merge."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_branches_and_prs
---

How a branch is cut, committed to and left behind once it merges. Its leaves:

- [[feedback_branch_from_main]]: every branch is cut from `origin/main`, never from another branch, merged, open or unpushed; a merged branch takes no more commits.
- [[feedback_bug_bot_is_ci_work]]: bug bot work takes a `ci/<number>-<slug>` branch and `ci:` commits, never `feature/`; "next feat" means the next game feature for players.
- [[feedback_read_the_pr_branch_not_main]]: investigate an open PR on its branch, not main.
- [[feedback_ai_repo_commits_to_main]]: volley-ai takes commits straight on main, no PRs, and each pushed change outside memory nodes and letters gets a battle. Running state such as handoffs is gitignored.
- [[feedback_merge_word_is_enough]]: "merging" or "continue" is the merge; move on. A report of an approved or ready PR states its state and stops.
- [[feedback_never_hand_type_signoff]]: let `git commit -s` write the sign-off.
- [[feedback_strip_debug_logs_before_commit]]: debug prints come out before the commit that ships the fix.
