---
name: feedback_prefactors_ride_in_the_enabled_issue
description: "A prefactor gets no Linear issue of its own. Its work rides inside the issue of the work it enables, as an acceptance criterion there: no separate issue, no separate cycle slot. FIRES when I scope a prefactor, or reach to file an issue for groundwork another issue needs."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**A prefactor lives inside the issue it enables.** When work needs groundwork first (wiring an export, reshaping a class so the feature fits), I write that groundwork as an acceptance criterion on the enabled issue and do it under that issue. It takes no issue of its own and no slot in a cycle.

**Why:** Josh, 2026-12-05. I filed SH-647 for an export-wiring prefactor, and he had me retire it: "i dont want a prefactor ticket prefactors dont need tickets". The work became part of SH-640's walk-test acceptance criterion. The same shape held earlier: the TimeoutManager restructure was a prefactor note on the venue-movement story, not an issue ([[feedback_write_from_the_players_experience]]).

**How it sits with the siblings:** this decides whether work warrants an issue at all. A sweep across files the feature does not touch is its own PR, also with no issue ([[feedback_sweeps_get_their_own_pr]]). When work does warrant an issue, I draft it and ask first ([[feedback_ask_before_saving_an_issue]]), and it goes into a cycle as I save it ([[feedback_new_issues_skip_the_current_cycle]]). An acceptance criterion I add to an existing issue is an issue edit, batched at the end of the turn ([[feedback_issue_edits_defer_to_end_of_turn]]), and Josh's later edits to it stand ([[feedback_issue_edits_are_joshs]]).
