---
name: feedback_on_return
description: "When the minion returns: check the worktree, catch a terse or aborted report, stop a minion left waiting on its own background work, put an issue's plan in a Linear document on the issue and save any other reusable report to a scratchpad."
metadata:
  node_type: memory
  parent: feedback_dispatch_process
  type: feedback
---

When the minion returns: check the main worktree for side-effects, catch a terse or aborted report, confirm a tier-2 minion actually verified. When the notification says a minion is waiting on its own background work, I check what it still runs and TaskStop it in the same turn once its work is done ([[feedback_minion_exits_at_report]]). A plan a Linear issue will carry goes in a Linear document attached to that issue ([[feedback_issue_plans_are_linear_documents]]). Any other report worth reusing goes into `volley-ai/scratchpads/<type>/`, uncommitted, for the next session to read ([[feedback_minion_reports_saved_to_scratchpads]]).

Its leaves:

- [[feedback_check_main_worktree_after_implementer_dispatch]]: after an implementer dispatch I `git status` the main tree and revert the resource files a Godot import rewrote.
- [[feedback_check_worktree_on_terse_report]]: a terse or cut-off report gets the worktree's `git status` before I trust nothing is pending.
- [[feedback_minions_reason_dont_substitute]]: a word-replacement brief has the minion read each occurrence and pick the word that carries the same meaning, never a blind substitution.
