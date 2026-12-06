---
name: feedback_what_to_delegate
description: What is mine to dispatch versus do in-thread: scope, WIP, agent choice.
metadata:
  node_type: memory
  parent: feedback_before
  type: feedback
---

What is mine to dispatch vs do in-thread, scope settled first, WIP kept low, the right agent picked. Implementation defaults to me now, not dispatch ([[feedback_stay_in_the_dispatcher_seat]]); docs on Volley's written surfaces go to `docs-tender`, with the branch, commit and PR paired around it; volley-ai updates go to the `memory-keeper` minion (it runs `reconcile`, and `bubble` when Josh says "bubble X"), and off-main work (sweeps, chores, small fixes, editor re-saves) is a minion's from branch to PR, fixes included, both in [[feedback_stay_in_the_dispatcher_seat]]; ticket drafting goes to a general-purpose minion loaded with the `tickets` skill, and the save stays Josh's go ([[feedback_ask_before_saving_an_issue]]); scene files are mine too, minding reload errors in Josh's open editor ([[feedback_scene_work_is_mine]]).
