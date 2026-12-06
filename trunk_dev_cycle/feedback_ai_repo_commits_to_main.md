---
name: feedback_ai_repo_commits_to_main
description: "volley-ai (the AI tooling and golden memory repo) takes commits straight on main, no branch, no PR. FIRES when about to branch, worktree, or open a PR in volley-ai. Only the game repo (shuck-dev/volley) uses PRs."
metadata:
  parent: feedback_branches_and_prs
  node_type: memory
  type: feedback
---

Changes to volley-ai (skills, agents, memory, scripts) commit directly on its `main`. No branch, no worktree, no PR. The PR flow (draft challenges, battles) is for the game repo.

**Why:** 2026-11-29, I opened volley-ai PRs #12 to #14 for a skill and agent change; Josh: "ai does not need prs right?" Branching also bit: local `main` ran ahead of `origin/main` with unpushed commits, so a branch cut from it carried 14 unrelated commits into the PR.

**How to apply:** in volley-ai, commit on `main` with `-s`. Push after every commit, without asking ([[feedback_commit_memory_promptly]]). Local `main` can carry Josh's own unpushed commits, which the push publishes too; that is expected, since he wants the bank pushed. Relates to [[feedback_main_stream_work_on_the_main_tree]], which applies to the game repo.
