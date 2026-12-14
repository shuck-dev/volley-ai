---
name: feedback_working_in_linear
description: "Branch: how I work on Linear's shared state (tickets, plan documents, cycles) alongside Josh. When to edit, how to treat his edits, and which Linear operations only Josh can undo. Descend here before any Linear write. Ticket prose itself is the tickets skill."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Linear is shared state Josh edits as much as I do, so every write is to something that may have moved since I last read it. Its leaves:

- [[feedback_call_them_issues]]: a Linear work item is an issue in chat and in new prose, whatever word a loaded skill uses; existing ticket-named skills and nodes wait for Josh to call their rename.
- [[feedback_file_reported_bugs_first]]: when Josh pastes an error or says "bug ...", filing the bug-report issue is my first move, without the ask; a bug fixed first gets its issue afterwards, linked `closes` to the PR.
- [[feedback_issue_edits_defer_to_end_of_turn]]: issue mutations wait until the end of the turn, surfaced together.
- [[feedback_ticket_edits_are_joshs]]: a ticket or plan doc that changed since I wrote it is Josh's edit; build on it, never restore mine.
- [[feedback_priority_is_joshs]]: priority is Josh's call; a ticket I file goes in with no priority unless he names one, and an edit leaves its priority as it stands.
- [[reference_linear_cycle_archive]]: an archived cycle comes back only through the team archive in the UI (`G` then `X`); the API has no `cycleUnarchive`.
- [[feedback_comment_only_when_asked]]: no Linear comment on my own initiative; only when Josh asks.
- [[feedback_ticket_plans_are_linear_documents]]: a plan or notes a ticket carries go in a Linear document attached to it; the body stays short and links to it.
- [[feedback_ask_before_saving_an_issue]]: I show a new ticket's draft in chat, then call `save_issue`; its permission prompt is Josh's go, with no separate ask in chat.
- [[feedback_prefactors_ride_in_the_enabled_ticket]]: a prefactor takes no ticket; it is an acceptance criterion on the ticket it enables.
- [[feedback_new_tickets_skip_the_current_cycle]]: new tickets go into the next cycle unless it has reached Linear's capacity; breaking bugs into the current one. A cycle spans as few projects as possible. Open Source Release tickets go in with no cycle.
- [[feedback_fall_back_to_linear_api]]: every issue change goes through the Linear tools, never a script or curl; a declined tool call goes to Josh. The PR link curl is the one carve-out; templates and custom views use the API.
- [[feedback_starting_a_ticket_moves_it_in]]: starting a ticket moves it in on the go: Dispatched, and the current cycle read live with `list_cycles` type current.
