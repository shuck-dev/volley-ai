---
name: bubble
description: Sub-agent only. Run by the memory-keeper minion when the dispatcher relays Josh saying "bubble X". Add a [[link]] to the node in a higher-level index node so the memory surfaces earlier when descending the trunk. One level at a time.
---

# Bubble

When Josh says "bubble \<node\>", the dispatcher sends `memory-keeper` with the node. I add a `[[link]]` to that node in a higher branch's index file. The linked node stays at its current depth; only the surface ref moves up. One level at a time. The edit lands in both banks through the `reconcile` skill.

**Example.** `feedback_free_worktree_branch_then_switch_in_place` lives under
`feedback_sending`. A `[[feedback_free_worktree_branch_then_switch_in_place]]`
line in `feedback_dispatch_process.md` surfaces it one level up.
