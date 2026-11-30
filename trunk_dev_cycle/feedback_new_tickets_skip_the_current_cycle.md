---
name: feedback_new_tickets_skip_the_current_cycle
description: "A new ticket does not join the current cycle unless all the cycle's other work is done; it goes to the next cycle or stays in the Vault. FIRES when I create a ticket, or reach to set a cycle on one."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**The current cycle is closed to new work until its own work is done.** When I create a ticket mid-cycle (a bug found in play, a follow-up), it goes to the next cycle or stays in the Vault, never into the current one, unless every other issue in the current cycle is finished. The cycle is a commitment; growing it hides whether that commitment was met.

**Why:** Josh, 2026-11-30, rejecting my move of a new bug ticket (SH-624) into the current Cycle 18: "we dont add to current unless all other work is done."
