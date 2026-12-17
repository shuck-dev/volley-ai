---
name: feedback_working_in_linear
description: "Branch: how I work on Linear's shared state (issues, plan documents, cycles) alongside Josh. Which work earns an issue, when to edit, how to treat his edits, and which Linear operations only Josh can undo. Descend here before any Linear write. Issue prose itself is the issues skill."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Linear is shared state Josh edits as much as I do, so every write is to something that may have moved since I last read it. Its leaves:

- [[feedback_when_work_earns_an_issue]]: an issue holds work that waits. Work done now, inside or beside the current work, gets none. A bug found mid-issue, a prefactor, a sweep, a follow-on landing next and a chore take no issue.
- [[feedback_call_them_issues]]: a Linear work item is an issue in chat and in new prose, and I check a reply for "ticket" before it goes out, because skill wording carries into chat.
- [[feedback_file_reported_bugs_first]]: when Josh pastes an error or says "bug ..." from a playtest or outside any issue's work, filing the bug-report issue is my first move, without the ask; a bug fixed first gets its issue afterwards, linked `closes` to the PR.
- [[feedback_issue_edits_defer_to_end_of_turn]]: issue mutations wait until the end of the turn, surfaced together.
- [[feedback_issue_edits_are_joshs]]: an issue or plan doc that changed since I wrote it is Josh's edit; build on it, never restore mine.
- [[feedback_priority_is_joshs]]: priority is Josh's call; an issue I file goes in with no priority unless he names one, and an edit leaves its priority as it stands.
- [[reference_linear_cycle_archive]]: an archived cycle comes back only through the team archive in the UI (`G` then `X`); the API has no `cycleUnarchive`.
- [[feedback_comment_only_when_asked]]: no Linear comment on my own initiative; only when Josh asks.
- [[feedback_issue_plans_are_linear_documents]]: a plan or notes an issue carries go in a Linear document attached to it; the body stays short and links to it.
- [[feedback_ask_before_saving_an_issue]]: I show a new issue's draft in chat, then call `save_issue`; its permission prompt is Josh's go, with no separate ask in chat.
- [[feedback_prefactors_ride_in_the_enabled_issue]]: a prefactor's work is an acceptance criterion on the issue it enables.
- [[feedback_new_issues_skip_the_current_cycle]]: new issues go into the next cycle unless it has reached Linear's capacity; breaking bugs into the current one. A cycle spans as few projects as possible. Open Source Release issues go in with no cycle.
- [[feedback_graduation_refills_upcoming_cycles]]: when an upcoming cycle has room, I refill it from the cycle after it, the last from the Vault, highest priority first, then oldest; the current cycle is never refilled this way.
- [[feedback_fall_back_to_linear_api]]: every issue change goes through the Linear tools, and a declined tool call goes to Josh. The PR link curl and a bulk move Josh asked me to script are the two carve-outs: many issues get one script run, not one prompt each. Templates and custom views use the API.
- [[feedback_starting_an_issue_moves_it_in]]: starting an issue moves it in on the go: Dispatched, and the current cycle read live with `list_cycles` type current.
