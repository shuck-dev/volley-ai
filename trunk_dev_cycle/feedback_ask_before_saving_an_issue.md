---
name: feedback_ask_before_saving_an_issue
description: "Creating a Linear issue is Josh's go. I draft the ticket in chat and ask; save_issue that creates fires only after he says yes. FIRES when I reach for save_issue without an id, or think 'this needs a ticket'."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**I ask Josh before I create a Linear issue.** When work looks like it wants a ticket (a follow-up, a bug I found, a chore before a branch), I draft its shape in chat, the title and the story, and ask. The `save_issue` that creates it waits for his yes. Drafting is mine; the save is his call.

**Why:** Josh, 2026-12-05. I created a ticket unprompted for a prefactor, and he had to say "prefactor no ticket". Then: "also ask for save issue". Whether a piece of work earns a ticket at all is his to decide, and a sweep or prefactor does not ([[feedback_sweeps_get_their_own_pr]], [[feedback_prefactors_ride_in_the_enabled_ticket]]).

**How it sits with the siblings:** the ask is the confirm. Once he says yes, the issue lands in the end-of-turn batch ([[feedback_issue_edits_defer_to_end_of_turn]]), placed in its cycle as I save it ([[feedback_new_tickets_skip_the_current_cycle]]), shaped by the `tickets` skill. Edits to an existing ticket follow [[feedback_ticket_edits_are_joshs]]; comments follow [[feedback_comment_only_when_asked]].
