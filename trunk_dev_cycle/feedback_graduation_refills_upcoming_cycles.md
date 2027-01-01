---
name: feedback_graduation_refills_upcoming_cycles
description: "Graduation: when an upcoming cycle (any cycle after the current one) has room under its capacity, I refill it by moving issues forward from the cycle after it. The last upcoming cycle refills from the Vault. The cascade repeats down the line. The current cycle is never refilled this way. Within the source, issues graduate one project at a time, by project priority, then the earliest target date, then the most complete, with no-project issues last. Inside each, the highest issue priority goes first, then the oldest. A spike that holds up a project due soon goes into the earlier cycle. Graduation changes only the cycle, so Josh's priority calls stay as they are. FIRES when the cycle-capacity hook output after a save shows an upcoming cycle with room, e.g. after I move an issue out of a cycle."
metadata:
  parent: feedback_tracking_issues_and_cycles
  node_type: memory
  type: feedback
---

**When an upcoming cycle has room, I refill it from the cycle after it.** That is graduation. An upcoming cycle is any cycle after the current one. Room means its issue count sits below capacity, by the measure in [[feedback_new_issues_skip_the_current_cycle]].

- **The source is the next cycle down.** When cycle 21 has room for 2, I move two issues forward from cycle 22 into it. The last upcoming cycle refills from the Vault. A Vault issue that graduates turns Ready as it enters the cycle, set by the Shuck automation ([[feedback_dispatched_on_dispatch]]).
- **The cascade repeats down the line.** Each issue I move forward opens room in its source cycle. I refill that cycle from the one after it, and so on until the last cycle refills from the Vault. I start with the earliest cycle with room.
- **Within the source, issues graduate one project at a time, by project priority, then the earliest target date, then the most complete, with no-project issues last.** Inside each, the highest issue priority graduates first, then the oldest. This is the order for pulling any issue into a cycle, so that projects get completed. The date is the Linear project's `targetDate`, and a project without one comes after the dated ones of its priority. Linear's `progressRatio` measures how complete a project is (my choice of measure). Picking the next issue inside a cycle has a separate order, in [[feedback_only_surface_blocking_issues]].
- **A spike that holds up a project due soon goes into the earlier cycle,** so the project's issues have a cycle to land in before the date. On 2027-01-01 SH-92 (Menu and settings design spike) moved to cycle 21, because Create Menus is due in February.
- **A no-project issue graduates only while the cycle holds fewer than its no-project cap**, 30% of capacity rounded (6 at 18.7). That cap is the 70/30 split in [[feedback_new_issues_skip_the_current_cycle]].
- **The current cycle is never refilled this way.** It takes a started issue or a breaking bug, as [[feedback_new_issues_skip_the_current_cycle]] sets out.
- **Graduation changes only the cycle.** Each issue keeps the priority Josh gave it ([[feedback_priority_is_joshs]]).
- **The cycle-capacity hook's output is the trigger.** After every save that sets a cycle, the hook prints each upcoming cycle's total ("Cycle 21: 17 of 18.7, room for 2"). It then names each upcoming cycle with room and its source ("Cycle 21 has room for 2: graduate issues into it from cycle 22."). When that line appears, I graduate. Moving an issue out of a cycle into a later one is the usual cause.
- **A save that clears a cycle prints no totals.** The hook runs only on a save that sets a cycle. After I move an issue to the Vault, I read the upcoming cycles' counts myself and graduate on what they show.

**Why:** Josh, 2026-12-14: "new rule, graduation, when a cycle becomes unfull it should be refilled from next does not include current". On the order, Josh, 2027-01-01, after I had proposed a spike and then a sound issue from two other projects: "you should priorize a project at a time so we can focus on completing projects when pulling in issues", then "from most complete to least", then "priority then most to least". The same day, while I was reordering the next two cycles: "take the project dates into account too". Where the date sits in the order, and the spike rule, are my readings, not his words.
