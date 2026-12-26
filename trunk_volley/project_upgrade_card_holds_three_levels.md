---
name: project_upgrade_card_holds_three_levels
description: "An upgrade card on the board holds at most three levels. A longer line splits into linked continuation cards, the way multiplier_cap runs on through multiplier_cap_2, _3 and _4. When a new piece does not fit the existing layout, I check how its siblings solve that before I change the layout. FIRES when adding an upgrade, adding levels to one, or about to change a layout so a new piece fits."
metadata:
  parent: project_item_and_upgrade_design
  node_type: memory
  type: project
---

**An upgrade card holds at most three levels.** I split a longer line into linked continuation cards, the way `multiplier_cap` runs on through `multiplier_cap_2`, `_3` and `_4`. Each continuation card:

- restarts its level values from the first step
- sets `required_upgrade` to the card before it
- sets `continues_upgrade` to the first card of the line
- repeats the display name, description and icon

A guard asserts the limit when upgrades load, through `UpgradeDefinition.MAX_LEVELS`. It arrives with volley PR #1640, still open on 2026-12-15.

**When a new piece does not fit the existing layout, I check how its siblings solve that before I change the layout.**

**Why:** 2026-12-15, building SH-697 on PR #1640, I put eight levels on one card and squeezed its level dots to fit. The sibling upgrades in the files I had already read showed the split. Josh: "you didnt split up the node?", then "put a guard or something to prevent that".
