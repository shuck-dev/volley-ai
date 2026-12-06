---
name: feedback_branches_and_prs
description: "Branch: how a change travels from branch to merge. Branch shape, PR slicing and drafts, sweeps, merges, the sign-off, and volley-ai's own commit-to-main rule. Descend here before cutting a branch, opening a PR, or acting on a merge."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

How a change travels from a branch to main, and what Josh's merge words mean. Its leaves:

- [[feedback_feature_pr_decomposition]]: each PR is a visible slice; mechanics before polish; one open PR per feature.
- [[feedback_sweeps_get_their_own_pr]]: a sweep goes in its own PR off main, with no ticket.
- [[feedback_coupled_prs_are_drafts]]: every PR opens draft and stays draft; only Josh flips it ready; PRs that build on each other stack by base branch, with changes merged up bottom to top.
- [[feedback_fresh_branch_after_merge]]: never pile commits onto a merged branch; cut a new one off main.
- [[feedback_merge_word_is_enough]]: "merging" or "continue" is the merge; move on.
- [[feedback_read_the_pr_branch_not_main]]: investigate an open PR on its branch, not main.
- [[feedback_never_hand_type_signoff]]: let `git commit -s` write the sign-off.
- [[feedback_ai_repo_commits_to_main]]: volley-ai takes commits straight on main, no PRs.
- [[feedback_pr_description_brevity]]: a PR body is short: what, why if non-obvious, any risk; the pr skill has the shape.
- [[feedback_public_surfaces_use_github_ids]]: public surfaces use GitHub IDs; Linear IDs stay on Linear.
- [[feedback_strip_debug_logs_before_commit]]: debug prints come out before the commit that ships the fix.
