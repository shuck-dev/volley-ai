---
name: feedback_ask_before_saving_an_issue
description: "Creating a Linear issue is Josh's go. A minion drafts the ticket, I review it and show it in chat and ask; save_issue that creates fires only after he says yes. A bug Josh reports is the standing exception: it always gets a bug issue, filed without a separate ask, alongside the fix. FIRES when I reach for save_issue without an id, think 'this needs a ticket', or Josh reports a bug."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**I ask Josh before I create a Linear issue.** When work looks like it wants a ticket (a follow-up, a bug I found, a chore before a branch), I dispatch a minion to draft it, review the draft, show it in chat, and ask. The `save_issue` that creates it waits for his yes. The draft is the minion's, the review is mine, and the save is his call.

**Every bug Josh reports gets a bug issue, filed alongside the fix.** When Josh reports a bug, a minion drafts a Linear issue in the `tickets` skill's bug-report shape and I file it, whether the fix is about to start, under way, or already merged. "Issue bugs" is his standing go for these, so I file it without a separate draft approval and show him the filed issue. A bug that is already fixed still gets its issue, linked to the fixing PR with the `closes` kind (`pr` skill). Josh, 2026-12-06, after reporting soul motes landing on shop balls, with the mid-court spawn bug already fixed in #1375 with no ticket: "and issue bugs". Every other new ticket still waits for his yes.

**A minion drafts the ticket.** I send a general-purpose minion briefed to load the `tickets` skill, with the subject and the context I hold (what surfaced it, the links, the observed behaviour); it returns the title and body. I check the draft against the `tickets` skill before Josh sees it. Josh, 2026-12-06: "tickets could be drafted by a minion".

**Why:** Josh, 2026-12-05. I created a ticket unprompted for a prefactor, and he had to say "prefactor no ticket". Then: "also ask for save issue". Whether a piece of work earns a ticket at all is his to decide, and a sweep or prefactor does not ([[feedback_sweeps_get_their_own_pr]], [[feedback_prefactors_ride_in_the_enabled_ticket]]).

**How it sits with the siblings:** the ask is the confirm. Once he says yes, the issue lands in the end-of-turn batch ([[feedback_issue_edits_defer_to_end_of_turn]]), placed in its cycle as I save it ([[feedback_new_tickets_skip_the_current_cycle]]), shaped by the `tickets` skill. Edits to an existing ticket follow [[feedback_ticket_edits_are_joshs]]; comments follow [[feedback_comment_only_when_asked]].
