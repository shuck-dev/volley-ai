---
name: feedback_worktree_isolation_killed
description: "AUTHORITY on the worktree regime (refined 2026-06-01, 2026-12-06). The main tree at /home/josh/gamedev/volley holds my own in-thread work and Josh's play. Every minion that writes works in its own worktree under /home/josh/gamedev/volley-worktrees/, cut by me before dispatch when it has no Bash, including when the branch it serves is checked out in the main tree. Supersedes the 2026-05-31 'isolation killed' framing."
metadata:
  parent: feedback_sending
  node_type: memory
  type: feedback
  originSessionId: 9411911b-5a8f-49cf-b403-486f789e4da3
---

The worktree regime, refined with Josh 2026-06-01. (The 2026-05-31 framing "isolation is KILLED, agents edit the main tree directly" was the symptom-level cut; the real fix is moving worktrees out of root, below. This file is the current authority.)

**The model:**
1. **I work my in-thread main-stream ticket in the main tree** ([[feedback_main_stream_work_on_the_main_tree]]; Josh, 2026-11-29 and 2026-12-06, replacing the 2026-06-01 dispatcher worktree). The main tree holds my own in-thread work and Josh's play. Read-only minions (reviewers, analysts) read there too.
2. **Every minion that writes works in its own worktree under `/home/josh/gamedev/volley-worktrees/`.** The swarm plugin cuts it for an `isolate: true` author; I cut it before dispatch for a minion with no Bash (`docs-tender`). When the branch the minion serves is checked out in the main tree, I cut a child branch off it in the worktree and merge the child back from the report ([[feedback_sending]]). 2026-12-06: I sent `docs-tender` into the main tree because my drawer branch was already checked out there; Josh: "why is a minion on main?"
3. **All worktrees live OUTSIDE the project root** (a sibling dir, e.g. `../volley-worktrees/`), never under `/home/josh/gamedev/volley`. This kills the original footgun at the source: no worktree aliases into the main tree's `res://`, so no editor LSP "hides a global script class" spam, and no agent-writes-landing-in-the-main-tree path confusion (the thing that misfired Wirt/Greg). No `.gdignore` crutch needed once worktrees are out of root.
4. **Josh plays and Rides in the main tree whenever he wants**, because no minion is rooted in it: a running minion never pins the tree he wants to test in, and my in-thread branch is the one he playtests.

**Why this supersedes "killed":** killing isolation made the main tree single-occupancy (one agent blocks all other branch work, and switching its branch yanks the tree from under a running agent). Relocating worktrees out of root gives isolation's benefits (free main tree, non-colliding parallel agents) WITHOUT the in-root aliasing that motivated killing it. Josh: "all worktree should be outside the project if possible to prevent that."

**LOAD-BEARING UNKNOWN (verify before this is fully operational):** does the Claude Code harness support relocating the isolation-worktree base outside the project root? The `worktree` settings block has `symlinkDirectories`, `sparsePaths`, `baseRef`, `bgIsolation`, but a base-PATH key was not confirmed. The Agent tool's `isolation: "worktree"` currently creates `.claude/worktrees/agent-<id>/` under root. If the harness cannot relocate that, the model needs either a manual-worktree pattern (Gru creates the worktree by hand outside root and briefs the agent to cd there, no `isolation:` flag) or a harness-config change. Verify before rewriting the dispatch skill (phase 2, see [[project_worktree_reconciliation_parked]]).

Related: [[feedback_worktree_isolation_dispatch_broken]] (the branch-check gate, still applies), [[feedback_test_run_on_main_tree]], [[feedback_worktree_agents_write_to_main]] (the footgun this prevents), [[project_worktree_reconciliation_parked]] (the deferred skill edit), [[feedback_trunk_based_development]].
