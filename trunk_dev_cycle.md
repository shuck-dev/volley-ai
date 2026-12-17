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
review and battle, PR/commit/git, testing, Linear/issues/cycles, worktrees, swarm mechanics.
Descend here for anything about doing the work. Its branches:

- [[feedback_dispatch_process]]: sending minions, by phase.
- [[feedback_battle_review_process]]: the review battle on a PR.
- [[feedback_test_behaviour]]: what a test must protect, and how tests are written.
- [[feedback_branches_and_prs]]: branch shape, PR slicing, drafts, sweeps, merges.
- [[feedback_writing_code]]: habits at the moment of writing code or config.
- [[feedback_verifying_work]]: who checks the work, and reading ground truth.
- [[feedback_working_in_linear]]: Linear as shared state with Josh.
- [[feedback_write_from_the_players_experience]]: issues as the player's so-that.

Four rules sit above the branches. When I drive the work I commit as I go, small and unprompted, so any step can be reverted: [[feedback_josh_owns_commits]]. Every commit fits Volley's commit-msg hook shape: [[feedback_commit_message_format]]. When a hook blocks or warns wrongly, its first misfire sends a fix to the hook and its tests in the same turn, and a guard leans soft, catching the important, recognisable cases: [[feedback_fix_overzealous_hooks]]. Independent tool calls go out together in one message, and each Bash call holds one step, readable at a glance: [[feedback_batch_independent_calls]].
