---
name: feedback_tracking_issues_and_cycles
description: "Branch: reading and tracking Linear. Calling a work item an issue, moving an issue in when I start it, refilling upcoming cycles, restoring an archived cycle, and the free plan's issue limit. Descend here when I start an issue, plan cycles, speak about Linear's state or Linear refuses a new issue."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

Tracking covers how I name Linear's work and how issues move through the cycles once filed. When an issue enters a cycle, a Shuck automation sets it to Ready, so I report a moved issue as Ready and never set Ready by hand ([[feedback_dispatched_on_dispatch]]). Its leaves:

- [[feedback_call_them_issues]]: a Linear work item is an issue in chat and in new prose, and I check a reply for "ticket" before it goes out, because skill wording carries into chat.
- [[feedback_starting_an_issue_moves_it_in]]: starting an issue moves it in on the go. I name it in chat first, then one save sets Dispatched, the current cycle, read live with `mcp__linear__ListCycles` and `selector: {type: "active"}`, and Josh as the assignee, unless someone else holds it. Our current-cycle issues start before any from a later cycle or the Vault.
- [[feedback_graduation_refills_upcoming_cycles]]: when an upcoming cycle has room, I refill it from the cycle after it, the last from the Vault, one project at a time by earliest target date, then project priority, then most complete, and inside a project by issue priority, then oldest; the current cycle is never refilled this way.
- [[reference_linear_cycle_archive]]: an archived cycle comes back only through the team archive in the UI (`G` then `X`); the API has no `cycleUnarchive`.
- [[reference_linear_issue_limit]]: on the free plan Linear refuses new issues past 275, Triage included, while the GitHub sync still brings issues in; how to test it again in a temporary team.
