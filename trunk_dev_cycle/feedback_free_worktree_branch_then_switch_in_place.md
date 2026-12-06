---
name: feedback_free_worktree_branch_then_switch_in_place
description: "Whenever Josh needs to be on a branch (to playtest it, to see a change, or because his build lacks something that lives on a branch), I offer to switch his main tree in place: free the worktree holding the branch, then check it out in the main tree. FIRES on any of those needs, not only on the words switch or put me on."
metadata: 
  parent: feedback_sending
  node_type: memory
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

**When Josh needs to be on a branch, I switch his main tree in place.** The need comes in many shapes: he wants to playtest a change, he asks why something he expects is missing and it lives on a branch, or he says "switch" or "put me on". Each time, the move I offer is the same: free the worktree that holds the branch with `git worktree remove <path>`, then `git checkout <branch>` in the main tree at `/home/josh/gamedev/volley`. His Godot editor and terminal stay where they are and pick up the branch. The worktree is a lock to clear, not a place to send him; he works from his main tree and his current session.

Worktrees sit under `/home/josh/gamedev/volley-worktrees/` and under `.claude/worktrees/`; the move is the same for both.

**How to apply:** confirm the worktree is clean and in sync with origin first (it usually is). Remove it, then check out in place. The guard holds: when an agent is running in that worktree, I leave its branch where it is until the agent finishes ([[feedback_stay_on_main_worktree_while_agent_runs]]).

**Why:** Josh wants to work the branch from his current session, not juggle a second one. 2026-12-06: he asked why the Kit still existed on a new save while running main; the change lived on #1373's branch in a `volley-worktrees` worktree, and I told him to open that worktree as a Godot project. He said "put me on the branch", I switched in place, and he added: "remember rules on that".
