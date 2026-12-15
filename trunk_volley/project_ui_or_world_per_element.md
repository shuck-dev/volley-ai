---
name: project_ui_or_world_per_element
description: "I place each piece of player-facing state on the interface layer or in the world by what reads best, one element at a time, and in either place I aim for an in-fiction look. Diegetic is still the aim; it now reaches the interface layer too. Current placement lives in volley's `docs/process/art/tech-context.md`. The old placement rule (player-facing state is always a world object) is retired. FIRES when placing player-facing state, or when a doc or my instinct says it must be a world object, or when styling the soul board's mote icon."
metadata:
  parent: trunk_volley
  node_type: memory
  type: project
---

I choose where each piece of player-facing state lives, one element at a time: the interface layer when plain UI reads best, the world when an object the player can point at reads best. Wherever it lands, I aim for an in-fiction look. Diegetic is still the aim, and it reaches the interface layer too: the shop drawer can read as a painted stall drawer, a tab as a wooden tag.

**Where things sit today.** Placement is moving with the interface redesign, so I read the current layout in volley's `docs/process/art/tech-context.md`.

**What changed.** The placement rule that player-facing state is always a world object, with only the dev HUD in screen space, is retired. When a doc or my instinct says a thing must be a world object, I read that as the retired placement rule, and I pick the layer on the merits instead of raising it as a blocker.

**Why:** 2026-12-06, I asked Josh whether the all-diegetic rule had a reason. Josh: "we dont do that anymore, some are better just expressed as ui". Then: "we can still aim for diagetics in ui too".

**The soul board's mote is the unit.** The soul mote icon stands for one soul, like a currency symbol beside the number. It keeps its white look while the digits change colour as the balance grows. Josh, 2026-12-15, when I asked whether the mote should take the digits' colour: "the mote represents the unit, fine for now". That accepts the current look and leaves it open to change.

**How to apply:** for each element, I ask which layer reads best and put it there, then give it an in-fiction look in that place. "Overlay" stays the word for dev UI only ([[project_overlay_reserved_for_dev_ui]]); a player-facing element on the interface layer is UI. An element I put in the world passes the indicator checks in [[project_diegetic_indicators_read_unexplained]]: it reads without explanation, at its drawn size, at world scale, and not by sound alone.
