---
name: trunk_dev_cycle
description: "How the work gets done: dispatch and minions, review and battle, PR/commit/git, testing, Linear, worktrees."
metadata: 
  node_type: memory
  slug: dev-cycle
  children_dir: trunk_dev_cycle/
  type: feedback
  originSessionId: 750fc386-96f7-4511-a3d3-efe767fb41ba
---

The software development cycle: how the work gets done. Planning, backlog, dispatch and minions,
review and battle, PR/commit/git, testing, Linear/tickets/cycles, worktrees, swarm mechanics.
Descend here for anything about doing the work. The review branch ([[feedback_battle_review_process]])
and the testing branch ([[feedback_test_behaviour]]) are the built, ordered examples; the rest
fills in as-we-go. When I drive the work I commit as I go, small and unprompted, so any step can be
reverted: [[feedback_josh_owns_commits]]. Every commit must fit Volley's commit-msg hook shape:
[[feedback_commit_message_format]]. volley-ai itself takes commits straight on main, no PRs:
[[feedback_ai_repo_commits_to_main]]. Josh saying he is merging, or that we continue, is the merge:
[[feedback_merge_word_is_enough]]. Each feature PR is a visible slice
([[feedback_feature_pr_decomposition]]), and a sweep goes in its own PR: [[feedback_sweeps_get_their_own_pr]]. A ticket or plan doc that changed since I wrote it is Josh's edit, kept as is: [[feedback_ticket_edits_are_joshs]].
