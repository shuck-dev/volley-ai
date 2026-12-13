---
name: feedback_on_return
description: "When the minion returns: check the worktree, catch a terse or aborted report, put a ticket's plan in a Linear document on the ticket and save any other reusable report to a scratchpad."
metadata:
  node_type: memory
  parent: feedback_dispatch_process
  type: feedback
---

When the minion returns: check the main worktree for side-effects, catch a terse or aborted report, confirm a tier-2 minion actually verified. A plan a Linear ticket will carry goes in a Linear document attached to that ticket ([[feedback_ticket_plans_are_linear_documents]]). Any other report worth reusing goes into `volley-ai/scratchpads/<type>/`, uncommitted, for the next session to read ([[feedback_minion_reports_saved_to_scratchpads]]).
