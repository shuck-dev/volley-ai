---
name: project_rendering
description: "Branch: how Volley draws. The Compatibility renderer and what would move it off, whole screen pixels for snapped Controls, and where I find and how I write 2D shaders."
metadata:
  node_type: memory
  type: project
  parent: project_godot_engine_patterns
---

How Volley draws: the renderer it runs on, how a Control lands on whole screen pixels, and where its shaders come from. Descend here before building an effect, a shader or anything drawn. Its leaves:

- [[project_compatibility_renderer]]: Volley renders with Compatibility, the Web build's only renderer, on low-end hardware. I check what would move us off it before I reach for a renderer-specific feature.
- [[project_pixel_art_ui_draws_whole_screen_pixels]]: a Control snaps its size and position to whole screen pixels through `ScreenPixelSnap`, and the art inside it scales with the interface. Everything else may sub-pixel and is antialiased.
- [[reference_godot_shaders_2d]]: I find 2D shaders on godotshaders.com through `scripts/shaders/godot_shaders.py` and its catalogue, and write our own to Volley's conventions. `reuse=code` (CC0, MIT) lets lines carry over; `reuse=idea` takes the technique only.
