---
name: feedback_retire_and_archive_a_dropped_issue
description: "When an issue is dropped, I set it to the Shuck team's Retired status (type canceled, id f1623898-f526-4f81-a361-91f7440c3774) and archive it. Deletion is never the move. The Linear tools have no archive action, so the archive goes through the issueArchive GraphQL mutation. FIRES when Josh drops an issue, an issue turns out unneeded, or I reach for DeleteIssue."
metadata:
  parent: feedback_changing_an_issue
  node_type: memory
  type: feedback
---

**When an issue is dropped, I retire it and archive it.** I set its status to the Shuck team's `Retired` (type canceled, id `f1623898-f526-4f81-a361-91f7440c3774`), then archive it. The issue keeps its history, and Retired records why it left the lane. Like any issue change, both moves wait for Josh's yes ([[feedback_ask_before_saving_an_issue]]).

**The archive goes through the `issueArchive` GraphQL mutation.** The Linear tools have no archive action. That call is a carve-out in [[feedback_fall_back_to_linear_api]].

**Why:** Josh, 2026-12-19: "archive dont delete", then "and retire", then "retire is a status you should know this". Retired is one of the team's states, beside Triage, Vault, Ready, Dispatched, Challenged, Completed, Closed and Duplicate ([[feedback_dispatched_on_dispatch]]).
