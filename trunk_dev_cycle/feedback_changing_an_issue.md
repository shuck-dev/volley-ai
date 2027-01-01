---
name: feedback_changing_an_issue
description: "Branch: changing an existing Linear issue. Edits batched at the end of the turn, Josh's edits kept, a dropped issue retired and archived, the standing archive sweep past 200 issues, which archives a project's issues only once the project is Completed, comments only when asked, plans in attached Linear documents, and every change made through the Linear tools. Descend here before editing, archiving, sweeping, commenting on or attaching to an issue."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

An issue may have moved since I last read it, so each change builds on its current state and goes through the Linear tools. Its leaves:

- [[feedback_issue_edits_defer_to_end_of_turn]]: issue mutations wait until the end of the turn, surfaced together.
- [[feedback_issue_edits_are_joshs]]: an issue or plan doc that changed since I wrote it is Josh's edit; build on it, never restore mine.
- [[feedback_retire_and_archive_a_dropped_issue]]: a dropped issue goes to the Retired status and is archived through `issueArchive`, never deleted. Retiring closes its linked open PRs, and a parent stays open when its last sub-issue closes. A parent whose remaining work is split into sub-issues closes.
- [[feedback_sweep_archives_completed_projects_only]]: archiving is my standing job. Past 200 unarchived issues, I sweep the Closed and Retired issues with no project or in a Completed one through `issueArchive`, with no per-sweep ask. An issue whose status is still Completed waits for its release. An issue in a project is archived only once that project's status is Completed, read live.
- [[feedback_comment_only_when_asked]]: no Linear comment on my own initiative; only when Josh asks.
- [[feedback_issue_plans_are_linear_documents]]: a plan or notes an issue carries go in a Linear document attached to it; the body stays short and links to it.
- [[feedback_fall_back_to_linear_api]]: every issue change goes through the Linear tools, and a declined tool call goes to Josh. The PR link curl, a bulk move Josh asked me to script (many issues get one script run, not one prompt each) and the `issueArchive` call (a dropped issue after Josh's yes, or the sweep of Closed and Retired issues) are the three carve-outs. Templates and custom views use the API.
