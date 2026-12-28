---
name: feedback_starting_an_issue_moves_it_in
description: "Starting an issue moves it in, in the same beat as the go: status to Dispatched (the Shuck team's started state) AND into the CURRENT cycle, read live with ListCycles selector type active, never taken from a handoff. In the same beat I assign the issue to Josh (Josh 2026-12-28: 'for any issues we pick up, assign them to me'), after naming it in chat by identifier and title. Before I start one I picked myself, I check that none of ours in the current cycle can move first. FIRES on the go to start an issue, before any recon."
metadata:
  parent: feedback_tracking_issues_and_cycles
  node_type: memory
  type: feedback
---

**Starting an issue moves it in: Dispatched, current cycle, assigned to Josh.** On the go to start an issue ("yes, start SH-640"), or when I pick one up to work it, I move it in first, in the same beat, before recon or dandori. One issue edit sets the status and the cycle:

- **Status: Dispatched**, the Shuck team's started state. The draft PR automation would move it there later; I move it at the go, so the board shows the work in hand from the start ([[feedback_dispatched_on_dispatch]]).
- **Cycle: the current one**, whether the issue had no cycle or sat in a later one. I read the current cycle live with `mcp__linear__ListCycles` and `selector: {type: "active"}`, and use the cycle it returns. A handoff's "current cycle" was true when it was written; it is a pointer, and the live read is the source. If no cycle is active, the status move stands alone. Entering the cycle fires the Shuck automation that sets Ready; my Dispatched in the same edit is the state I report ([[feedback_dispatched_on_dispatch]]).

**When we pick up an issue, I assign it to Josh.** Josh, 2026-12-28: "for any issues we pick up, assign them to me", then "just add as rule". My reading, which his words do not spell out: picking up means starting, so I assign the issue at the same moment it moves in. An issue that is only filed stays unassigned. An issue already assigned to someone else keeps its assignee.

**Before the assignment, I name the issue in chat by its identifier and title** ([[feedback_ids_carry_their_title]]). The `issue-move-gate` hook passes a status and cycle edit and asks Josh about any other, so an assignment prompts him, and the prompt shows only an ID. On 2026-12-28 he declined the assignment of SH-823, Take Over from Autoplay, and asked "what issue is that?". Naming it first is my reading of that question.

**Before I move in an issue I picked myself, I check the current cycle.** An issue from a later cycle or the Vault starts only when none of ours in the current cycle can move, or Josh names it ([[feedback_only_surface_blocking_issues]]).

Filing places an issue by plan ([[feedback_new_issues_skip_the_current_cycle]]); starting places it by fact, so the cycle shows the work actually in hand. Josh has authorised the status and cycle edit: the go to start is the go to move it in.

**Why:** Josh, 2026-12-06, as I started SH-637, planned for cycle 19 while 18 was active: "and when you start bring into cycle". Later that day I said "yes, start SH-640" and began recon without moving it; Josh: "you didnt move it in?". Then I moved SH-638, SH-639 and SH-640 to Dispatched but left them in cycle 19, because the handoff had called 19 the current cycle when the current one was 18; Josh: "they are still in 19".
