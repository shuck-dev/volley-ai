---
name: feedback_on_return
description: "When the minion returns: check the worktree, catch a terse or aborted report, save a reusable report to a scratchpad."
metadata:
  node_type: memory
  parent: feedback_dispatch_process
  type: feedback
---

When the minion returns: check the main worktree for side-effects, catch a terse or aborted report, confirm a tier-2 minion actually verified. A report worth reusing goes into `volley-ai/scratchpads/<type>/`, uncommitted, for the next session to read ([[feedback_minion_reports_saved_to_scratchpads]]).
