---
name: project_pixel_art_ui_draws_whole_screen_pixels
description: "Small pixel-art UI draws in whole real screen pixels. I round each art pixel up to a whole number of device pixels from the viewport's final transform, and regenerate the drawing when the viewport resizes. `scripts/hud/segment_display.gd` is the pattern. FIRES when building or reviewing any small pixel-art UI element."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: project
---

**Small pixel-art UI draws in whole real screen pixels.** I take the screen scale from the viewport's final transform, times the node's canvas transform. I round each art pixel up to a whole number of device pixels at that scale, so the art never shrinks. I redraw from that size whenever the viewport resizes.

`scripts/hud/segment_display.gd` in the volley repo is the pattern. `pixels_per_glyph_pixel()` rounds the scale up with a small tolerance, so float noise on an exact scale adds no extra pixel. The display reads its scale from `get_viewport().get_final_transform()` and redraws on `size_changed`.

**Why:** Josh decided this on 2026-12-09. The scoreboard's seven-segment digits (PR #1471) set the pattern, and the display's own comment gives the reason: pixel art reads only on whole pixels.
