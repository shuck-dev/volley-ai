---
name: project_pixel_art_ui_draws_whole_screen_pixels
description: "Sub-pixel drawing and antialiasing are fine for drawn UI in general. Pixel-built glyphs, where every pixel is part of the design, are the one exception: the volley count's seven-segment display (`scripts/hud/segment_display.gd`) draws on whole real screen pixels at any window resolution. It draws in real screen pixels from the viewport's final transform, takes ceil(screen scale) screen pixels per glyph pixel, rounds its corner to a whole screen pixel, and redraws on the viewport's size_changed. FIRES when building or reviewing a pixel-built glyph, or any drawn UI that might be held to whole pixels."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: project
---

**Sub-pixel drawing and antialiasing are fine for drawn UI.** Smooth shapes such as circles, arcs and dials draw with `antialiased = true` on `draw_circle`, `draw_arc` and `draw_line`. The feeder dial's inset, gauge and knob draw this way. Josh, 2026-12-10, on the dial inset: "wouldnt anitaliasing be easier for the inset?", then "sub pixels are fine, it is not for the count as the pixels matter on the seg display".

**Pixel-built glyphs draw on whole screen pixels.** A pixel-built glyph is one where every pixel is part of the design, such as the volley count's seven-segment digits. Its edges and thicknesses fall on whole real screen pixels at whatever resolution the window runs at. No fractional position or scale blurs them. The rule is where the edges land. It is not upscaled pixel art that keeps chunky pixels when blown up. Josh, 2026-12-10, on the volley count: "for the volley count not really pixel art in the way that blowing up keep pixels but more it never subpixels".

For a pixel-built glyph, I draw in real screen pixels. I take the screen scale from the viewport's final transform, times the node's canvas transform. One glyph pixel takes ceil(screen scale) screen pixels, so the glyph never shrinks. I round the drawing's corner to a whole screen pixel. I redraw from that size whenever the viewport's `size_changed` fires.

`scripts/hud/segment_display.gd` in the volley repo is the pattern. `pixels_per_glyph_pixel()` rounds the scale up with a small tolerance, so float noise on an exact scale adds no extra pixel. The display reads its scale from `get_viewport().get_final_transform()`, rounds its corner with `.round()`, and redraws on `size_changed`.

**Why:** Josh decided this on 2026-12-09. The scoreboard's seven-segment digits (PR #1471) set the pattern, and the display's own comment gives the reason: pixel art reads only on whole pixels. On 2026-12-10 he narrowed it to pixel-built glyphs and left other drawn UI free to antialias.
