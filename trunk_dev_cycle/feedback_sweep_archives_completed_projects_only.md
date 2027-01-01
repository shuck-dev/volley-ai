---
name: feedback_sweep_archives_completed_projects_only
description: "Archiving Linear issues is my standing job. When the workspace passes 200 unarchived issues, I run the sweep without asking. It archives Closed and Retired issues that have no project or sit in a project whose status is Completed, read live from Linear, through the issueArchive GraphQL mutation. A Completed issue waits until its release moves it to Closed. Issues in a project with any other status stay unarchived, finished and Retired ones included, even at 100% progress. FIRES WHEN I read the workspace's issue count, after filing issues, when I sweep, tidy, clean up or bulk-archive Linear issues, or pick which issues to archive. A single dropped issue is feedback_retire_and_archive_a_dropped_issue."
metadata:
  parent: feedback_changing_an_issue
  node_type: memory
  type: feedback
---

**Archiving Linear issues is my standing job.** When the workspace passes 200 unarchived issues, I run the sweep without asking each time. The sweep archives finished issues, where finished means Closed (my reading, below), and Retired issues. It takes them from two places:

- Closed and Retired issues that have no project
- Closed and Retired issues in a project whose status is Completed

**Why:** Josh, 2027-01-01: "issue archiving is just a bit annoying". I asked him: "Shall I take over Linear archiving? Whenever the count passes 200, I'd archive finished issues that have no project, as well as the ones in completed projects you've already cleared." Josh: "y". I had also offered to shorten the team's auto-archive period, and he chose the sweep, so that setting stays as [[reference_linear_cycle_archive]] records it. Retired issues joined the same day. I told him I had narrowed "finished" to Closed, and he said: "don't forget about retired".

**When I sweep Linear issues, I archive an issue that sits in a project only once that project's status is Completed.** Issues in a project with any other status stay unarchived, finished ones included.

**Why:** Josh, 2026-12-26: "new rule, on issue sweep don't archive issues in non completed project".

**During a sweep, I archive the Closed and Retired issues in a Completed project without asking each time.** The archive goes through the `issueArchive` GraphQL mutation, a carve-out in [[feedback_fall_back_to_linear_api]], because the Linear tools have no archive action. On 2026-12-26 I asked Josh: "when I sweep, can I archive finished issues in a completed project without asking you each time? Linear's own tools can't archive, so I'd have to use its API directly, and today I'm only allowed to do that for dropped issues you've agreed to." I repeated it later that day: "may I archive finished issues in completed projects during a sweep without asking each time?" Josh: "y".

The rest is my reading, not Josh's words:

- **Finished means the issue's status is Closed, so its release is verified in production.** This reading dates from 2027-01-01 and narrows what Josh said yes to. It applies with no project and in a Completed project alike. A Completed issue waits, because `scripts/linear/close_released.py` does not ask Linear for archived issues and would never close it ([[feedback_carnival_scope_since_last_release]]).
- **A Retired issue has no release to wait for,** so the close script does not matter to it. Josh's project rule still holds for it: in a project with any status other than Completed, the sweep leaves it.
- **Open: Duplicate and other cancelled issues.** Josh has not said whether the sweep takes them, so I leave them out.
- **I read the count when I have a reason to look at the workspace,** such as after filing issues. Nothing triggers the sweep automatically.
- **I read the project's status live, from Linear, at the time of the sweep.** A project whose issues are all done can still have another status. On 2026-12-26 Create Automation Loop had every active issue Completed and progress at 100%, while its status still said In Progress. Its issues stay unarchived until that status changes to Completed.
- **This rule covers sweeps.** A single dropped issue is retired and archived after Josh's yes, as [[feedback_retire_and_archive_a_dropped_issue]] sets out.
