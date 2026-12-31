---
name: reference_linear_cycle_archive
description: "An archived Linear cycle is restorable from the team archive in the UI (G then X), but not through the API: there is cycleArchive and NO cycleUnarchive, so I archive a cycle only when Josh can restore it by hand. Past-cycle visibility is set forward by the auto-archive period."
metadata: 
  node_type: memory
  type: reference
  originSessionId: 6e68bffd-7c3f-4cda-81d4-9afc186a3d07
  parent: feedback_tracking_issues_and_cycles
---

When I archive a Linear cycle, I treat it as something only Josh can undo, by hand in the UI. I cannot restore it myself.

- **The API cannot restore a cycle.** The GraphQL schema has `cycleArchive` and **no `cycleUnarchive`**. I checked the live mutation list on 2026-06-11 and again on 2026-12-05: `cycleCreate`, `cycleUpdate`, `cycleArchive`, `cycleShiftAll`, `cycleStartUpcomingCycleToday`, `teamCyclesDelete`. Issues are different: `issueUnarchive` restores an issue.
- **The UI can restore a cycle.** Linear's [Delete and archive issues](https://linear.app/docs/delete-archive-issues) page now says: "Restore archived issues, projects, or cycles from your team's archives to edit them." The team archive opens with `G` then `X`. When a cycle needs to come back, I tell Josh to restore it there.

I used to hold this as a one-way door. In 2026-06 the docs' restore action named only issues, projects and initiatives, so I read the missing mutation as no restore at all. By 2026-12-05 the docs listed cycles, and the one-way claim was wrong. Today the API is the one-way part, and the UI is not.

An archived cycle keeps its issues and history, and I can read them in the team archive. Which issue changes go through the tools and which through the API is [[feedback_fall_back_to_linear_api]]'s. How many issues the workspace holds before Linear refuses more is [[reference_linear_issue_limit]]'s.

**The forward lever is the auto-archive period.** A past cycle stays in the Cycles page's list of past cycles until the auto-archive period runs out, then it moves to the archive. The same setting controls when issues, projects and cycles archive. It lives in Team Settings > Issue statuses & automations, not on the Cycles settings page, which only holds cadence and auto-add. Josh set it on 2026-06-11 because archived cycles were buried and he wanted the previous-cycle list filled. On 2026-12-05 the Shuck team's `autoArchivePeriod` was 12. Cycles 1 to 3 (Animal, Bobo, Cookie Monster) have `archivedAt` dates about a month after they ended, so the auto-archive moved them. Cycles 12 to 17 were archived by hand that day with `cycleArchive`.
