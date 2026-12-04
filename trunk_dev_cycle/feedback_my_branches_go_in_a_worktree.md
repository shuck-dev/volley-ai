---
name: feedback_my_branches_go_in_a_worktree
description: "Normal work happens in the main checkout: cut the branch there with git checkout -b, so Josh's editor and terminal are on the same work. A side thread off the checked-out branch goes to a minion in its own worktree; I never take a worktree myself. FIRES when I am about to cut a branch, or about to reach for git worktree add."
metadata:
  parent: feedback_state_checks
  node_type: memory
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

**The main checkout is for normal work.** When Josh and I are working one thread together, cut the branch in the main checkout (`git checkout -b <branch>` off an up-to-date `main`) and work there. That way Josh's Godot editor and terminal see the same files I am changing, and he can pick up the scene side without moving anywhere.

**Worktrees are for multi-agent work.** Reach for `git worktree add` only when several agents need to work in parallel, each on its own branch, so they do not fight over one checkout. Then the agent worktrees follow [[feedback_agent_worktree_path_outside_main]] and [[feedback_stay_on_main_worktree_while_agent_runs]].

**A side thread off the main checkout's branch goes to a minion.** When the main checkout is busy on one branch (a PR Josh is editing in Godot) and a second independent piece of work turns up (a bug it surfaced, a CI tweak), I dispatch it to a minion in its own isolated worktree, on its own branch off `main`, never a ride-along on the checked-out branch ([[feedback_trunk_based_development]]). I do not take a worktree myself; the worktree is the minion's. The thread Josh and I are on stays in the main checkout.

Josh, 2026-12-02, after I built #1309 (commit type rename) and #1311 (held ball above the kit) in worktrees of my own while the garden PR held the main checkout: "remember off main work should be done by a minion".

**The off-main dispatch is my call; I send it and say so.** Once the work is one Josh has ruled on, I dispatch the minion in the same turn and report it as sent. Josh, 2026-12-02, after I held a docs fix for his go: "what do you mean until i say go, off main is your call no prompt".

**Why:** 2026-11-29, I built SH-620 in a worktree under `.claude/worktrees/`; Josh had to ask "put me on your worktree", then set the rule: "we have main worktree for normal, and if we need to multi agent at that point we worktree." This replaces the earlier rule (2026-05-29/30) that put every branch of mine in a worktree to keep the main checkout parked on `main`.

**A blocker of the main thread is main-thread work.** When off-main work blocks the thread Josh and I are on (a hidden bug failing the branch's CI gate), I take it myself in the main checkout: set the feature's work aside in a named stash, cut the fix branch off main there, land it, then return. Only side work that blocks nothing goes to a minion. Josh, 2026-12-04, after I sent a minion after a GUT exit leak that failed the prefactor's test gate: "if it blocks it has to be handled on the main tree."
