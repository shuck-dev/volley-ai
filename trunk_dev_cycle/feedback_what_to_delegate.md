---
name: feedback_what_to_delegate
description: "What is mine to dispatch versus do in-thread: scope, WIP, agent choice."
metadata:
  node_type: memory
  parent: feedback_before
  type: feedback
---

What is mine to dispatch vs do in-thread, scope settled first, WIP kept low, the right agent picked. Implementation defaults to me now, not dispatch ([[feedback_stay_in_the_dispatcher_seat]]); docs on Volley's written surfaces go to `docs-tender`, with the branch, commit and PR paired around it; volley-ai updates go to the `memory-keeper` minion (it runs `reconcile`, and `bubble` when Josh says "bubble X"), and off-main work (sweeps, chores, small fixes, editor re-saves) is a minion's from branch to PR, fixes included, both in [[feedback_stay_in_the_dispatcher_seat]]; ticket drafting goes to a general-purpose minion loaded with the `tickets` skill, and the save stays Josh's go ([[feedback_ask_before_saving_an_issue]]); scene files are mine too, minding reload errors in Josh's open editor ([[feedback_scene_work_is_mine]]).

Its leaves:

- [[feedback_stay_in_the_dispatcher_seat]]: I implement game code myself by default; dispatch is for bulk or parallel work.
- [[feedback_dispatch_work_keep_reasoning]]: I dispatch when the value is the work and keep it in-thread when the value is the reasoning.
- [[feedback_dispatch_first]]: I finish an in-flight dispatch sequence before stopping to confirm with Josh.
- [[feedback_resolve_scope_before_dispatch]]: Josh settles every scope branch before the brief goes out.
- [[feedback_brief_names_judgment_not_mechanics]]: a brief names the artifact and the judgment and trusts the minion's skills for mechanics.
- [[feedback_agent_prompt_economy]]: briefs stay tight to cut token and startup cost.
- [[feedback_dispatcher_focus_low_wip]]: I keep few coordination threads open and drive one to done before the next.
- [[feedback_pick_reviewer_for_review_jobs]]: a review job goes to a read-only reviewer, never an author.
- [[feedback_swarm_paired_dispatch]]: when a repo policy forces two agents' outputs into one commit, I dispatch them as a pair.
- [[feedback_scene_work_is_mine]]: I author scene files myself, minding unsaved tabs in Josh's editor.
