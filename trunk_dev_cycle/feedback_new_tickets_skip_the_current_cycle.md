---
name: feedback_new_tickets_skip_the_current_cycle
description: "New tickets land in the Vault with no cycle, and Josh promotes them; I never set a cycle on one I create. The current cycle takes new work only once all its other work is done. Rides are the one exception. FIRES when I create a ticket, or reach to set its cycle or status."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**New tickets land in the Vault, and Josh promotes them.** A ticket I create (a bug found in play, a follow-up, a new slice) gets no cycle and the default Vault status. Moving it into a cycle is Josh's call, not mine; I do not set one, and I do not ask which cycle unless he raises it. Rides are the exception, filed straight into the active cycle: [[feedback_ride_definition_and_lifecycle]].

**The current cycle is closed to new work until its own work is done.** When cycles do come up, a new ticket goes to the next cycle or stays in the Vault, never into the current one, unless every other issue there is finished. The cycle is a commitment; growing it hides whether that commitment was met.

**Why:** Josh, 2026-04-28 (in the Ride memory): new tickets land at Vault and he promotes them. Josh, 2026-11-30, rejecting my move of a new bug (SH-624) into the current Cycle 18: "we dont add to current unless all other work is done." The Vault rule had lived only as a line inside the Ride exception, so it did not fire on an ordinary ticket.
