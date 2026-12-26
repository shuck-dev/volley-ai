---
name: feedback_sweep_archives_completed_projects_only
description: "When I sweep Linear issues, I archive an issue that sits in a project only once that project's status is Completed, read live from Linear. Issues in a project with any other status stay unarchived, finished ones included, even at 100% progress. FIRES WHEN I sweep, tidy, clean up or bulk-archive Linear issues, or pick which finished issues to archive. A single dropped issue is feedback_retire_and_archive_a_dropped_issue."
metadata:
  parent: feedback_changing_an_issue
  node_type: memory
  type: feedback
---

**When I sweep Linear issues, I archive an issue that sits in a project only once that project's status is Completed.** Issues in a project with any other status stay unarchived, finished ones included.

**Why:** Josh, 2026-12-26: "new rule, on issue sweep don't archive issues in non completed project".

The rest is my reading of that rule, not Josh's words:

- **I read the project's status live, from Linear, at the time of the sweep.** A project whose issues are all done can still have another status. On 2026-12-26 Create Automation Loop had every active issue Completed and progress at 100%, while its status still said In Progress. Its issues stay unarchived until that status changes to Completed.
- **This rule covers sweeps.** A single dropped issue is retired and archived after Josh's yes, as [[feedback_retire_and_archive_a_dropped_issue]] sets out.
