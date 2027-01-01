---
name: feedback_ai_repo_commits_to_main
description: "volley-ai (the AI tooling and golden memory repo) and the private office repo shuck-dev/office take commits straight on main, no branch, no PR. A change outside memory nodes and letters pushed there still gets a battle on the pushed commits. FIRES when about to branch, worktree, or open a PR in volley-ai or office, and when I push a change outside memory nodes and letters there. Running state (handoffs, the usage log, scratchpads) is gitignored and stays local. FIRES too when a session or hook starts producing a new generated file in volley-ai, or is about to commit one. Only the game repo (shuck-dev/volley) uses PRs."
metadata:
  parent: feedback_branch_hygiene
  node_type: memory
  type: feedback
---

Changes to volley-ai (skills, agents, memory, scripts) commit directly on its `main`. No branch, no worktree, no PR. The PR flow (draft challenges, bot verdicts, the merge gate) is for the game repo.

**A change outside memory nodes and letters pushed here or to `shuck-dev/office` gets a battle**, by the battle skill's rule (When to battle).

**Running state stays out of git.** Running state is what sessions write as they run: records of the work, not rules or tooling. I gitignore it and keep it on disk: `handoffs/`, `usage/usage.jsonl` and `scratchpads/`. Letters stay tracked. Josh, 2027-01-01: "running state like hand offs should be gitignored". volley-ai is public, and until that day it tracked every handoff and the usage log. His 2026-12-26 words on minion reports draw the same line: "the ai repo holds the shape not running content" ([[feedback_minion_reports_saved_to_scratchpads]]).

**Why:** 2026-11-29, I opened volley-ai PRs #12 to #14 for a skill and agent change; Josh: "ai does not need prs right?" Branching also bit: local `main` ran ahead of `origin/main` with unpushed commits, so a branch cut from it carried 14 unrelated commits into the PR.

**How to apply:** in volley-ai, commit on `main` with `-s`. Push after every commit, without asking ([[feedback_commit_memory_promptly]]). Local `main` can carry Josh's own unpushed commits, which the push publishes too; that is expected, since he wants the bank pushed. Relates to [[feedback_main_stream_work_on_the_main_tree]], which applies to the game repo.
