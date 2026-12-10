---
name: project_pixel_art_ui_draws_whole_screen_pixels
description: "Drawn UI never lands on a sub-pixel. Its edges and thicknesses fall on whole real screen pixels at whatever resolution the window runs at, with no blur from fractional positions or scales. The rule is where edges land, not chunky pixels kept when the art is blown up. I draw in real screen pixels from the viewport's final transform, take ceil(screen scale) screen pixels per art pixel, round the corner to a whole screen pixel, and redraw on the viewport's size_changed. `scripts/hud/segment_display.gd` is the pattern. FIRES when building or reviewing any drawn UI element."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: project
---

**Drawn UI never lands on a sub-pixel.** Its edges and thicknesses fall on whole real screen pixels at whatever resolution the window runs at. No fractional position or scale blurs them. The rule is where the edges land. It is not upscaled pixel art that keeps chunky pixels when blown up. Josh, 2026-12-10, on the volley count: "for the volley count not really pixel art in the way that blowing up keep pixels but more it never subpixels".

I draw in real screen pixels. I take the screen scale from the viewport's final transform, times the node's canvas transform. One art pixel takes ceil(screen scale) screen pixels, so the art never shrinks. I round the drawing's corner to a whole screen pixel. I redraw from that size whenever the viewport's `size_changed` fires.

`scripts/hud/segment_display.gd` in the volley repo is the pattern. `pixels_per_glyph_pixel()` rounds the scale up with a small tolerance, so float noise on an exact scale adds no extra pixel. The display reads its scale from `get_viewport().get_final_transform()`, rounds its corner with `.round()`, and redraws on `size_changed`.

**Why:** Josh decided this on 2026-12-09. The scoreboard's seven-segment digits (PR #1471) set the pattern, and the display's own comment gives the reason: pixel art reads only on whole pixels. On 2026-12-10 he refined it to the sub-pixel rule above.
