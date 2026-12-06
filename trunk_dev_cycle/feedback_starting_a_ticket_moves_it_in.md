---
name: feedback_starting_a_ticket_moves_it_in
description: "Starting a ticket moves it in, in the same beat as the go: status to Dispatched (the Shuck team's started state) AND into the CURRENT cycle, read live with list_cycles type=current, never taken from a handoff. FIRES on the go to start a ticket, before any recon."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**Starting a ticket moves it in: Dispatched, current cycle.** On the go to start a ticket ("yes, start SH-640"), or when I pick one up to work it, I move it in first, in the same beat, before recon or dandori. One ticket edit sets both:

- **Status: Dispatched**, the Shuck team's started state. The draft PR automation would move it there later; I move it at the go, so the board shows the work in hand from the start ([[feedback_dispatched_on_dispatch]]).
- **Cycle: the current one**, whether the ticket had no cycle or sat in a later one. I read the current cycle live with `list_cycles` type current and use the cycle it returns. A handoff's "current cycle" was true when it was written; it is a pointer, and the live read is the source. If no cycle is active, the status move stands alone.

Filing places a ticket by plan ([[feedback_new_tickets_skip_the_current_cycle]]); starting places it by fact, so the cycle shows the work actually in hand. Josh has authorised both edits: the go to start is the go to move it in.

**Why:** Josh, 2026-12-06, as I started SH-637, planned for cycle 19 while 18 was active: "and when you start bring into cycle". Later that day I said "yes, start SH-640" and began recon without moving it; Josh: "you didnt move it in?". Then I moved SH-638, SH-639 and SH-640 to Dispatched but left them in cycle 19, because the handoff had called 19 the current cycle when the current one was 18; Josh: "they are still in 19".
