---
name: feedback_sending
description: "Issuing the dispatch: the worktree isolation regime, paths, and cwd."
metadata:
  node_type: memory
  parent: feedback_dispatch_process
  type: feedback
---

Sending the minion: how the dispatch is issued and the isolation regime around it.

**Every minion that writes works in its own worktree under `/home/josh/gamedev/volley-worktrees/`.** The swarm plugin makes it for an `isolate: true` author; for a minion with no Bash (`docs-tender`) I cut it myself before I send, and brief the minion with that path. This holds when the branch the minion serves is checked out in the main tree: git keeps one branch to one checkout, so I cut a child branch off it in the worktree (`git worktree add -b <child> /home/josh/gamedev/volley-worktrees/<slug> <branch>`) and merge the child into the branch in the main tree from the minion's report. The main tree at `/home/josh/gamedev/volley` holds my own in-thread work and Josh's play; read-only minions (reviewers, analysts) read there too. Authority: [[feedback_worktree_isolation_killed]]. 2026-12-06: my drawer branch (`feature/1312-shop-drawer`) was checked out in the main tree, I reasoned "the branch is already here, so the minion can write here", and sent `docs-tender` to edit docs in the main tree. Josh: "why is a minion on main?"

How a dispatch goes out depends on the harness ([[feedback_dispatch_tool_by_harness]]). On Claude Code I use the Agent tool, as the `dispatch` skill's Sending section says. On OpenCode I use the swarm tools, as its `opencode.md` and [[feedback_swarm_dispatch_tools]] say: swarm_dispatch fans minions out in parallel and non-blocking, codename carried as the session title, isolate:true for writers.

Every dispatch goes out in the background, without exception ([[feedback_background_subagents]]). That one fires on every send, whether through the swarm tools or a plain `subagent` call; read it before any other child here.

The worktree-isolation depth beneath, paths, cwd, baseRef, the main-tree collision hazards, lives in the children ([[feedback_worktree_agents_write_to_main]], [[feedback_agent_worktree_path_outside_main]], [[feedback_worktree_cleanup_per_stage]] and kin). On OpenCode the swarm tools wrap that depth.

Its other leaves:

- [[feedback_reviewer_no_checkout_in_main_worktree]]: a reviewer on the main tree never runs `gh pr checkout`, which would switch Josh's checkout.
- [[feedback_free_worktree_branch_then_switch_in_place]]: when Josh needs to be on a branch, I free the worktree holding it and switch his main tree in place.
