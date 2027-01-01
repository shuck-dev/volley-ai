---
name: reference_linear_issue_limit
description: "On the free plan, Linear refuses a new issue past 275, not at its stated 250, with USAGE_LIMIT_EXCEEDED on activeIssueCount. Triage issues count. The GitHub sync still brings new GitHub issues in while Linear is full. FIRES WHEN Linear refuses an issue, the issue count nears 250, or I test the limit again."
metadata:
  parent: feedback_tracking_issues_and_cycles
  node_type: memory
  type: reference
---

**When Linear is full, an issue filed on GitHub still arrives.** The limit stops issues created in Linear and leaves the GitHub sync running. I measured both on 2026-12-31, in our real workspace on the free plan. Josh, that day: "write that down somewhere".

- **The cut-off is 275.** The free plan's stated limit is 250 issues. Single new issues were accepted up to 275, then refused with `USAGE_LIMIT_EXCEEDED` on `activeIssueCount`. A batch of 45 at 255 was refused whole while a single issue still went in, which fits the 275 cut-off. I tried only that one batch, so a batch being refused whole when it would pass 275 is my reading, not a measured rule.
- **Triage issues count.** The filler sat almost all in Triage and still reached the limit.
- **The sync carries on.** While Linear refused new issues, a new GitHub issue arrived in Triage within 10 seconds. Renaming a linked GitHub issue came across too.
- **Not tested:** whether a second cut-off sits well above 275, and whether archived issues count. I believe archived issues do not count, but I have not measured it.

The workspace held 122 unarchived issues that day. When the count passes 200, I run the archive sweep ([[feedback_sweep_archives_completed_projects_only]]).

**To test it again, I put the filler in a temporary second team.** The sync is tied to the Shuck team, so filler there would open issues on the public repo. Afterwards I delete each filler issue with `issueDelete(permanentlyDelete: true)`, then the team with `teamDelete`. Josh, 2026-12-31: "make sure filler is deleted not archived after". That covers filler only: a real issue we drop is archived ([[feedback_retire_and_archive_a_dropped_issue]]). I ask Josh before another run, as before any issue save ([[feedback_ask_before_saving_an_issue]]).

Archiving a cycle is [[reference_linear_cycle_archive]]'s.
