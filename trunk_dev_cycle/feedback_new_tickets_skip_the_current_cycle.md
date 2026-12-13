---
name: feedback_new_tickets_skip_the_current_cycle
description: "A new ticket goes into the NEXT cycle automatically, unless that cycle is full: its issue count (Duplicate and Canceled excluded) has reached Linear's capacity, the average issues completed over the last three cycles that completed work. A spike goes into the first cycle whose following cycle still has room, because the feature tickets it files land in the cycle after it. A breaking bug goes into the CURRENT cycle. Otherwise the current cycle takes no new work until its own is done. A cycle spans as few projects as possible: a ticket that brings a new project in is the first to wait. Rides are filed into the active cycle too. Open Source Release tickets go in with no cycle for now. Starting a ticket is its own leaf, feedback_starting_a_ticket_moves_it_in. FIRES when I create a ticket or reach to set its cycle."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**I place every new ticket in a cycle as I create it.**

- **Default: the next cycle.** A follow-up, a slice, a non-breaking bug goes straight into the next cycle, unless that cycle is already full; then it waits in the Vault for Josh.
- **Full means the next cycle has reached its capacity.** Capacity is the average number of issues completed over the last three cycles that completed any work. A cycle is full once its issue count reaches that capacity, with Duplicate and Canceled issues left out of the count. This is Linear's own measure: cycle capacity "is calculated from the velocity of the previous three completed cycles, i.e. the number of issues or estimate points completed in these cycles" ([Linear, Cycles](https://linear.app/docs/use-cycles)).
- **I compute capacity through the GraphQL API before I file.** The API exposes no capacity field. A `Cycle` carries only `issueCountHistory`, `scopeHistory`, `completedScopeHistory`, `inProgressScopeHistory` and `progress`. I read the team's cycles with `includeArchived: true` and take the last value of each cycle's `completedScopeHistory` as its completed count. Cycles 12 to 17 show 0 or 2 completed, apparently because their issues closed outside Linear's completed category. I skip them.
- **The fit against Linear's dial.** On 2026-12-13 I checked the computation against Josh's Linear readings. Cycle 19 (Piggy) came to 18.7 capacity and 23 issues, 123%, where Linear shows 122%. Cycle 20 came to 18.7 capacity and 30 issues, 161%, matching Linear. Cycle 18 (Lew) does not fit: Linear shows 96%, and the cause is unexplained.
- **A spike goes into the first cycle whose following cycle still has room.** A spike files feature tickets as its deliverable. Those tickets land in the cycle after the spike's. I place the spike where the cycle after it sits under capacity, by the measure above. While that cycle is full, I push the spike one cycle later. SH-660 Goblin Spike sits in cycle 21. It stays there only if cycle 22 has room for the tickets it files. Josh, 2026-12-13: "also spikes are used to generate more issues so usually get sent out until the one after it is not full".
- **A cycle spans as few Linear projects as I can keep it to.** Each project in a cycle is a context switch. When I file into a cycle, I prefer tickets from projects the cycle already holds. A ticket that brings a new project into the cycle is the first to wait in the Vault. The same order holds when a full cycle needs a ticket bumped, and when I recommend what goes next. Josh, 2026-12-13: "also ideally cycles should contain as little projects as possible to avoid context switching".
- **Cycle success is a separate figure.** Linear's "cycle success" counts completed issues fully and started ones at a quarter. I read fullness from capacity alone.
- **A breaking bug: the current cycle.** Something that errors or breaks play (a crash, a script error every frame) goes into the current cycle, because it blocks the work there.
- **Otherwise the current cycle is closed to newly filed work** until its own work is done. Growing it hides whether its commitment was met.
- **Rides** go into the active cycle, in Ready: [[feedback_ride_definition_and_lifecycle]].
- **Open Source Release tickets go in with no cycle, for now.** A ticket in the Linear project "Open Source Release" is filed under that project with its cycle field empty. The next-cycle default covers every other ticket. I filed SH-682 to SH-685 into cycle 20, and Josh, 2026-12-08: "open source dont go into cycles rn".
- **A ticket I start moves into the current cycle**, with its status to Dispatched, on the go: [[feedback_starting_a_ticket_moves_it_in]]. Filing places a ticket by plan; starting places it by fact.

**Why:** Josh, 2026-11-30, after I left two new bugs in the Vault: "they go into next auto unless full and if breaking bug like this, goes into current." Earlier the same day: "we dont add to current unless all other work is done." This replaces an April rule (new tickets land in the Vault and Josh promotes them), which had lived as a line in the Ride memory.
Josh first set fullness against the previous cycle: "compare against prev for reference." Full then meant the next cycle held as many issues as the previous one. On 2026-12-13 Josh replaced that with Linear's capacity, as above ("yes").

Corrects: on 2026-12-13 I filed SH-713 and SH-714 into cycle 20 while it already stood at 161% of capacity. Josh declined moving them to the Vault, so they stay in cycle 20. Before I set a new ticket's cycle, I compute the next cycle's capacity and issue count.

A full next cycle means the ticket waits in the Vault, so Josh sees the overflow and decides what gets bumped, not a roll to the cycle after (Josh chose this over rolling forward). A spike is the one placement that rolls forward, to the first cycle whose following cycle has room for what it files.
