---
name: feedback_retire_and_archive_a_dropped_issue
description: "When an issue is dropped, I set it to the Shuck team's Retired status (type canceled, id f1623898-f526-4f81-a361-91f7440c3774) and archive it. Deletion is never the move. I remove a sub-issue's parent link before I retire it, because closing the last open sub-issue closes the parent and the parent's open PRs. The Linear tools have no archive action, so the archive goes through the issueArchive GraphQL mutation. FIRES when Josh drops an issue, an issue turns out unneeded, I reach for DeleteIssue, or a PR or an issue changes with no command behind it."
metadata:
  parent: feedback_changing_an_issue
  node_type: memory
  type: feedback
---

**When an issue is dropped, I retire it and archive it.** I set its status to the Shuck team's `Retired` (type canceled, id `f1623898-f526-4f81-a361-91f7440c3774`), then archive it. The issue keeps its history, and Retired records why it left the lane. Like any issue change, each move waits for Josh's yes ([[feedback_ask_before_saving_an_issue]]).

**The archive goes through the `issueArchive` GraphQL mutation.** The Linear tools have no archive action. That call is a carve-out in [[feedback_fall_back_to_linear_api]].

**Before I retire a sub-issue, I remove its parent link.** Retiring a sub-issue can take its parent and the parent's open PRs with it. When an issue's last open sub-issue closes, Linear closes the parent to the same status. Retiring an issue closes its linked open PRs on GitHub under Josh's account. I work in this order:

1. Remove the sub-issue's parent link.
2. Retire the sub-issue, then archive it.
3. Read the old parent's state and the state of its linked PRs, to confirm nothing else moved.

**When a PR or an issue changes with no command behind it, I read the linked issue's activity first.** Linear's activity shows what moved the issue and when. I read it before I ask Josh whether he did it.

Corrects: on 2026-12-21 I retired SH-806, the only child of SH-805, at 12:05:06. Linear retired SH-805 in the same second, and #1748 closed at 12:05:07 as J-Melon. I told Josh I could not find the cause and asked if he had closed it. SH-805's activity showed it.

**Why:** Josh, 2026-12-19: "archive dont delete", then "and retire", then "retire is a status you should know this". Retired is one of the team's states, beside Triage, Vault, Ready, Dispatched, Challenged, Completed, Closed and Duplicate ([[feedback_dispatched_on_dispatch]]).
