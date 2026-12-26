---
name: project_pixel_art_ui_draws_whole_screen_pixels
description: "A Control whose edges must land on whole screen pixels snaps its size and position through `ScreenPixelSnap` (`scripts/components/screen_pixel_snap.gd`), and snaps again whenever the viewport size changes. The art inside it scales with the interface: the volley count draws at one size, like the soul balance board (#1733). Everything else may land on sub-pixels and is antialiased: vector shapes (draw_circle, draw_arc, draw_line), text and painted art. The feeder's dial inset is the antialiased example. FIRES when building or reviewing anything drawn, to decide which case it is."
metadata:
  parent: project_rendering
  node_type: memory
  type: project
---

**A Control snaps its size and position to whole screen pixels.** I snap through `ScreenPixelSnap`, `scripts/components/screen_pixel_snap.gd` in the volley repo (#1738). It reads a Control's screen transform as `get_viewport().get_final_transform()` times the Control's canvas transform. `snap_size()` rounds the Control's size up to whole screen pixels, and a small tolerance keeps float noise on an exact scale from adding an extra pixel. `snapped_position()` and `snap_position()` move the Control onto a whole screen pixel. `BarTag` (`scripts/hud/bar_tag.gd:40,53`) and `UpgradeHoverCard` (`scripts/hud/upgrades/upgrade_hover_card.gd:121,129`) snap through it, and each snaps again on the viewport's `size_changed`. Josh, 2026-12-26, choosing between keeping the wider rule and narrowing it to what the code does: "Narrow it (Recommended)".

**The art inside a snapped Control scales with the interface.** The volley count, where the rule began, draws at one size and scales like the soul balance board (#1733).

**Everything else may land on sub-pixels and is antialiased.** That covers vector shapes (`draw_circle`, `draw_arc`, `draw_line` with `antialiased = true`), text and painted art. Josh, 2026-12-10, on the dial inset: "wouldnt anitaliasing be easier for the inset?", then "sub pixels are fine, it is not for the count as the pixels matter on the seg display".

**The antialiased example is the feeder's dial inset**, `scripts/components/dial_inset.gd`. It draws its face with `draw_circle` and its rim with `draw_arc`, both antialiased.

**Why:** Josh decided the whole-pixel drawing on 2026-12-09, when the scoreboard's seven-segment digits (PR #1471) set the pattern. On 2026-12-10 he scoped it to pixel-grid sources, where each source pixel is part of the design, and left everything else to antialias. That rule drew a pixel-grid source at a whole number of screen pixels per source pixel, from an origin snapped to a whole screen pixel. Josh, 2026-12-10, on the volley count: "for the volley count not really pixel art in the way that blowing up keep pixels but more it never subpixels". On 2026-12-20 #1733 kept the volley count at one size, and #1738 moved the snapping into `ScreenPixelSnap`, which snaps a Control's size and position only. On 2026-12-26 Josh narrowed the rule to that.
