---
name: project_ui_or_world_per_element
description: "I place each piece of player-facing state on the interface layer or in the world by what reads best, one element at a time, and in either place I aim for an in-fiction look. Diegetic is still the aim; it now reaches the interface layer too. The kit is UI, the shop becomes a drawer there (SH-633), the volley plaque stays in the world. The old placement rule (player-facing state is always a world object) is retired, though docs may still state it. FIRES when placing player-facing state, or when a doc or my instinct says it must be a world object."
metadata:
  parent: trunk_volley
  node_type: memory
  type: project
---

I choose where each piece of player-facing state lives, one element at a time: the interface layer when plain UI reads best, the world when an object the player can point at reads best. Wherever it lands, I aim for an in-fiction look. Diegetic is still the aim, and it reaches the interface layer too: the shop drawer can read as a painted stall drawer, a tab as a wooden tag.

**Where things sit today.** The kit is UI on the interface layer. The shop becomes a drawer there, with a tab carrying the soul count (SH-633). World readouts like the volley plaque stay in the world, because that suits them.

**What changed.** The placement rule that player-facing state is always a world object, with only the dev HUD in screen space, is retired. `docs/process/art/tech-context.md` ("Two layers, one diegetic") and other docs still state it; they are being updated in the SH-633 drawer PR, so the docs may lag this node. When a doc or my instinct says a thing must be a world object, I read that as the retired placement rule, and I pick the layer on the merits instead of raising it as a blocker.

**Why:** 2026-12-06, I asked Josh whether the all-diegetic rule had a reason. Josh: "we dont do that anymore, some are better just expressed as ui". Then: "we can still aim for diagetics in ui too".

**How to apply:** for each element, I ask which layer reads best and put it there, then give it an in-fiction look in that place. "Overlay" stays the word for dev UI only ([[project_overlay_reserved_for_dev_ui]]); a player-facing element on the interface layer is UI. An element I put in the world passes the indicator checks in [[project_diegetic_indicators_read_unexplained]]: it reads without explanation, at its drawn size, at world scale, and not by sound alone.
