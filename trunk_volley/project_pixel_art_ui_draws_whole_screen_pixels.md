---
name: project_pixel_art_ui_draws_whole_screen_pixels
description: "Anything drawn from a pixel grid, where each source pixel is part of the design, renders at an integer number of screen pixels per source pixel, with its origin snapped to a whole screen pixel. Both are recomputed from the viewport's final transform whenever the viewport size changes. Everything else may land on sub-pixels and is antialiased: vector shapes (draw_circle, draw_arc, draw_line), text and painted art. `ScreenPixelSnap` (`scripts/components/screen_pixel_snap.gd`) is the worked example of the pixel grid, and the feeder's dial inset of the antialiased case. FIRES when building or reviewing anything drawn, to decide which case it is."
metadata:
  parent: project_rendering
  node_type: memory
  type: project
---

**Anything drawn from a pixel grid renders at whole screen pixels.** A pixel grid here means a source where each pixel is part of the design. It renders at an integer number of screen pixels per source pixel, with its origin snapped to a whole screen pixel. I recompute both from the viewport's final transform, times the node's canvas transform, whenever the viewport size changes. Josh, 2026-12-10, on the volley count: "for the volley count not really pixel art in the way that blowing up keep pixels but more it never subpixels".

**Everything else may land on sub-pixels and is antialiased.** That covers vector shapes (`draw_circle`, `draw_arc`, `draw_line` with `antialiased = true`), text and painted art. Josh, 2026-12-10, on the dial inset: "wouldnt anitaliasing be easier for the inset?", then "sub pixels are fine, it is not for the count as the pixels matter on the seg display".

**The pixel-grid example is `ScreenPixelSnap`**, `scripts/components/screen_pixel_snap.gd` in the volley repo (#1738). It reads a Control's screen transform as `get_viewport().get_final_transform()` times the Control's canvas transform. `snap_size()` rounds the Control's size up to whole screen pixels, and a small tolerance keeps float noise on an exact scale from adding an extra pixel. `snapped_position()` and `snap_position()` move the Control onto a whole screen pixel. `BarTag` (`scripts/hud/bar_tag.gd:40,53`) and `UpgradeHoverCard` (`scripts/hud/upgrades/upgrade_hover_card.gd:121,129`) snap through it, and each snaps again on `size_changed`. The volley count, where the rule began, now draws at one size and scales with the interface like the soul balance board (#1733).

**The antialiased example is the feeder's dial inset**, `scripts/components/dial_inset.gd`. It draws its face with `draw_circle` and its rim with `draw_arc`, both antialiased.

**Why:** Josh decided the whole-pixel drawing on 2026-12-09, when the scoreboard's seven-segment digits (PR #1471) set the pattern. On 2026-12-10 he scoped it to pixel-grid sources and left everything else to antialias.
