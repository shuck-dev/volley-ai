---
name: feedback_my_branches_go_in_a_worktree
description: "Normal work happens in the main checkout: cut the branch there with git checkout -b, so Josh's editor and terminal are on the same work. Worktrees are only for running several agents in parallel. FIRES when I am about to cut a branch, or about to reach for git worktree add."
metadata:
  parent: feedback_state_checks
  node_type: memory
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

**The main checkout is for normal work.** When Josh and I are working one thread together, cut the branch in the main checkout (`git checkout -b <branch>` off an up-to-date `main`) and work there. That way Josh's Godot editor and terminal see the same files I am changing, and he can pick up the scene side without moving anywhere.

**Worktrees are for multi-agent work.** Reach for `git worktree add` only when several agents need to work in parallel, each on its own branch, so they do not fight over one checkout. Then the agent worktrees follow [[feedback_agent_worktree_path_outside_main]] and [[feedback_stay_on_main_worktree_while_agent_runs]].

**A second independent thread still gets its own branch off `main`**, never a ride-along on the branch currently checked out ([[feedback_trunk_based_development]]). Check `git branch --show-current` before the first edit of the new thread, and switch branches in the main checkout (commit or carry the current work first).

**Why:** 2026-11-29, I built SH-620 in a worktree under `.claude/worktrees/`; Josh had to ask "put me on your worktree", then set the rule: "we have main worktree for normal, and if we need to multi agent at that point we worktree." This replaces the earlier rule (2026-05-29/30) that put every branch of mine in a worktree to keep the main checkout parked on `main`.
