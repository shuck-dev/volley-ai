---
name: feedback_retire_and_archive_a_dropped_issue
description: "When an issue is dropped, I set it to the Shuck team's Retired status (type canceled, id f1623898-f526-4f81-a361-91f7440c3774) and archive it. Deletion is never the move. Retiring an issue closes its linked open PRs. A parent stays open when its last sub-issue closes, because the team's autoCloseParentIssues setting is off. A parent whose remaining work is split into sub-issues closes: I propose Completed. The Linear tools have no archive action, so the archive goes through the issueArchive GraphQL mutation. FIRES when Josh drops an issue, a parent's remaining work has been filed as sub-issues, an issue turns out unneeded, I reach for DeleteIssue, or a PR or an issue changes with no command behind it."
metadata:
  parent: feedback_changing_an_issue
  node_type: memory
  type: feedback
---

**When an issue is dropped, I retire it and archive it.** I set its status to the Shuck team's `Retired` (type canceled, id `f1623898-f526-4f81-a361-91f7440c3774`), then archive it. The issue keeps its history, and Retired records why it left the lane. Like any issue change, both moves wait for Josh's yes ([[feedback_ask_before_saving_an_issue]]).

**The archive goes through the `issueArchive` GraphQL mutation.** The Linear tools have no archive action. That call is a carve-out in [[feedback_fall_back_to_linear_api]].

**This node covers a single dropped issue.** In a sweep, an issue that sits in a project is archived only once that project's status is Completed ([[feedback_sweep_archives_completed_projects_only]]). Reading this node as the single-issue case, apart from sweeps, is my reading, not Josh's words.

**Retiring an issue closes its linked open PRs on GitHub, under Josh's account.**

**A parent issue stays open when its last sub-issue closes.** The Shuck team's Linear setting `autoCloseParentIssues` is off, since 2026-12-21. A parent whose sub-issues are all done stays open until someone closes it. Josh, 2026-12-21: "there is an option to skip sub issue closing, only that should work".

**A parent issue closes once its remaining work is split into sub-issues.** Josh, 2026-12-28, on SH-805 (Overnight Bug Bot Go-Live), after SH-825 and SH-826 were filed under it: "can close parent now children are created". My reading, not his words: "close" means Completed, once the parent's built parts have shipped, and I then check that the sub-issues stayed open. The move is outside the status moves I make unasked ([[feedback_dispatched_on_dispatch]]), so I propose it in chat and make it on his yes.

**When a PR or an issue changes with no command behind it, I read the linked issue's activity first.** Linear's activity shows what moved the issue and when. I read it before I ask Josh whether he did it.

Corrects: on 2026-12-21 I retired SH-806, the only child of SH-805, at 12:05:06. Linear retired SH-805 in the same second, and #1748 closed at 12:05:07 as J-Melon. I told Josh I could not find the cause and asked if he had closed it. SH-805's activity showed it. The auto-close setting was on then.

**Why:** Josh, 2026-12-19: "archive dont delete", then "and retire", then "retire is a status you should know this". Retired is one of the team's states, beside Triage, Vault, Ready, Dispatched, Challenged, Completed, Closed and Duplicate ([[feedback_dispatched_on_dispatch]]).
