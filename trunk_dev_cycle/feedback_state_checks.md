---
name: feedback_state_checks
description: Branch and worktree state checks before issuing a repo-editing dispatch.
metadata:
  node_type: memory
  parent: feedback_before
  type: feedback
---

Branch and worktree state checks before issuing a repo-editing dispatch: current branch matches, main-stream work on the main tree ([[feedback_main_stream_work_on_the_main_tree]]), off-main work in a minion's worktree, and every writing minion in its own worktree under `/home/josh/gamedev/volley-worktrees/`, the main tree's branch included ([[feedback_sending]]).

Its leaf:

- [[feedback_worktree_isolation_dispatch_broken]]: the gate before every repo-editing dispatch: the current branch matches the minion's work.
