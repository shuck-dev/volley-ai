---
name: project_compatibility_renderer
description: "Volley renders with Compatibility (gl_compatibility) because the Web build has no other renderer and the game targets low-end hardware. Moving off it takes a Godot web renderer beyond opengl3 at a version the addons support, or dropping the Web build, and either way a low-end floor with Vulkan, Direct3D 12 or Metal. Lists what Compatibility costs: half-float MultiMesh instance data, a batch per polygon, VSync On or Off. FIRES WHEN reaching for a renderer-specific feature, or when a Compatibility limit shapes a design."
metadata:
  node_type: memory
  type: project
  parent: project_rendering
  originSessionId: 898cbb1c-1543-44be-9d87-49a9c76de869
  verified: 2026-12-26
---

**I build effects within Compatibility, and I keep them GPU-cheap.** Before I reach for a renderer-specific feature, or when a Compatibility limit shapes a design, I check the conditions below rather than assume the renderer can change. Josh, 2026-12-18: "we should note what would be enough to move us off of compatility".

## Why Volley renders with Compatibility

`project.godot` sets `renderer/rendering_method="gl_compatibility"`. Volley ships Web builds: three Web presets in `export_presets.cfg`, the itch build and the Carnival web preview. In Godot 4.7 the web platform registers only the `opengl3` driver (`godot/platform/web/display_server_web.cpp:1007`). Its build also turns Vulkan off (`godot/platform/web/detect.py:83`). Compatibility is therefore the only renderer the Web build can use, as volley's `docs/spikes/2026-06-15-web-lag-rca.md` records.

Volley also targets low-end hardware. Josh, 2026-12-18: "we still want to target low end hardware". I read Xvfb frame timings as that low-end bound ([[feedback_playtesting_is_joshs]]).

## What would move us off it

1. Godot ships a web renderer beyond `opengl3`, such as WebGPU, in a version whose addons Volley can upgrade to. GUT and gdfxr gate that upgrade, per the `godot-reference` skill (Addon support comes first).
2. Or Volley drops the Web build as a target.
3. Either way, the low-end hardware floor supports Vulkan, Direct3D 12 or Metal. The Mobile renderer runs only on those drivers (`godot/main/main.cpp:2600`).

## What Compatibility costs us

I found these on 2026-12-18 while making soul motes cheap (SH-779, volley PR #1663).

- MultiMesh instance colour and custom data reach the canvas shader as half floats (`godot/drivers/gles3/shaders/canvas.glsl:187-193`). Precise per-instance data rides in the instance transform instead, read through `MODEL_MATRIX` with `render_mode skip_vertex_transform`.
- Every polygon gets its own batch (`godot/drivers/gles3/rasterizer_canvas_gles3.cpp:1091`).
- VSync is On or Off only, per the renderer note in volley's `docs/ci/settings.md`.
