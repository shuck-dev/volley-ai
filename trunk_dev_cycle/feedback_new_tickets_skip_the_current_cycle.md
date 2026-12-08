---
name: feedback_new_tickets_skip_the_current_cycle
description: "A new ticket goes into the NEXT cycle automatically, unless that cycle is full. A breaking bug goes into the CURRENT cycle. Otherwise the current cycle takes no new work until its own is done. Rides are filed into the active cycle too. Open Source Release tickets go in with no cycle for now. Starting a ticket is its own leaf, feedback_starting_a_ticket_moves_it_in. FIRES when I create a ticket or reach to set its cycle."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**I place every new ticket in a cycle as I create it.**

- **Default: the next cycle.** A follow-up, a slice, a non-breaking bug goes straight into the next cycle, unless that cycle is already full; then it waits in the Vault for Josh. **Full** means the next cycle already holds as many issues as the previous cycle held (`list_cycles` with type previous, its issue count; not the completed count, which Linear leaves at 0 because issues close by hand). Cycle 17 held 24, Cycle 18 started at 25.
- **A breaking bug: the current cycle.** Something that errors or breaks play (a crash, a script error every frame) goes into the current cycle, because it blocks the work there.
- **Otherwise the current cycle is closed to newly filed work** until its own work is done. Growing it hides whether its commitment was met.
- **Rides** go into the active cycle, in Ready: [[feedback_ride_definition_and_lifecycle]].
- **Open Source Release tickets go in with no cycle, for now.** A ticket in the Linear project "Open Source Release" is filed under that project with its cycle field empty. The next-cycle default covers every other ticket. I filed SH-682 to SH-685 into cycle 20, and Josh, 2026-12-08: "open source dont go into cycles rn".
- **A ticket I start moves into the current cycle**, with its status to Dispatched, on the go: [[feedback_starting_a_ticket_moves_it_in]]. Filing places a ticket by plan; starting places it by fact.

**Why:** Josh, 2026-11-30, after I left two new bugs in the Vault: "they go into next auto unless full and if breaking bug like this, goes into current." Earlier the same day: "we dont add to current unless all other work is done." This replaces an April rule (new tickets land in the Vault and Josh promotes them), which had lived as a line in the Ride memory.
Josh, on what makes a cycle full: "compare against prev for reference." A full next cycle means the ticket waits in the Vault, so Josh sees the overflow and decides what gets bumped, not a roll to the cycle after (Josh chose this over rolling forward).
