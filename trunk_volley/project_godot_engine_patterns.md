---
name: project_godot_engine_patterns
description: "Branch: how to write code correctly within Godot/GDScript, its constraints, quirks, and idioms. Descend here for engine-specific patterns: the effect system for interface-contract patterns, resizing bounds for layout, a scene node's authored resting transform, a node subsystem as its own instanced scene, fold reimport, the stale editor filesystem cache, Resource clustering, asserts on setup() arguments with exports left to the scene wiring test, reading autoloads directly, the 2D shader catalogue and its reuse rule, the UID alphabet, the addon gate on an engine bump, editor writes sorted into stale saves and normalisations, a typed constant array of packed arrays that reads back garbage, why Volley renders with Compatibility and what would move it off. Distinct from godotiq tooling and from gameplay/canon."
metadata:
  node_type: memory
  type: project
  parent: trunk_volley
  originSessionId: e473c2e1-e0c5-42cf-be21-266863354c95
---

Working correctly within the Godot engine and GDScript: the patterns and idioms Volley uses to work with Godot's constraints. Descend here when writing or structuring engine-level code. Its leaves:

- [[project_godot_interface_via_effect_pattern]]: Volley's interface-contract idiom uses the effect system's `assert(false, "must override")` base-method pattern.
- [[feedback_no_node2d_scale]]: I resize the real bounds for layout and collision; Node2D scale is for rendering transforms.
- [[feedback_scene_nodes_rest_where_authored]]: a scene-authored node rests at a transform set in the scene, and code moves it from that rest read in `_ready`. Only a runtime-instanced node takes its whole transform from code.
- [[feedback_subsystems_get_their_own_scene]]: a node that brings its own children, materials or sub-resources, and could serve more than one host, is its own scene under the matching `scenes/` folder, instanced by its host. A host scene holds its own structure and instances, not their internals.
- [[feedback_godot_fold_needs_reimport]]: work merged in from another worktree needs `godot --headless --import` before GUT means anything. A save that drops `uid=` means a stale editor filesystem cache, which I rebuild with the editor closed. A hand-written import file waits on an import.
- Clustered `@export` tunables follow volley's `BEST_PRACTICES.md`: `@export_group` for values one node owns, a `Resource` with a `.tres` when they are shared, swapped as a set or saved.
- Every `@export` is a scene wire, and `tests/smoke/test_scene_wiring.gd` checks each one, per volley's `BEST_PRACTICES.md` (No singleton groups). I put `assert` on `setup()` arguments, which nothing else checks, and leave exports to the test. Source: the 2026-12-10 docs change, after an export assert in #1485's tests.
- [[feedback_read_autoloads_directly]]: new code reads autoloads by global name, no injection seam (tests/TESTING.md).
- [[project_compatibility_renderer]]: Volley renders with Compatibility, the Web build's only renderer, on low-end hardware. I check what would move us off it before I reach for a renderer-specific feature.
- [[reference_godot_engine_source]]: the 4.7.2 engine source at ~/gamedev/godot, pinned to the build; ground engine claims in it. An engine bump waits until every committed addon supports the new version.
- [[reference_godot_shaders_2d]]: I find 2D shaders on godotshaders.com through `scripts/shaders/godot_shaders.py` and its catalogue, and write our own to Volley's conventions. `reuse=code` (CC0, MIT) lets lines carry over; `reuse=idea` takes the technique only.
- [[reference_godot_uid_alphabet]]: a hand-written UID uses `a`-`y` and `0`-`8` and fits a signed 64-bit int; I encode a random 62-bit int.
- [[feedback_editor_resaves_over_switched_branch]]: I sort each editor write. A stale save from another branch I restore. A normalisation of the current file I commit in its own editor re-save PR. A silent save over my edit I trace to two editor settings and answer with Reload from disk. Focus rescans and imports, and saves nothing.
- [[project_pixel_art_ui_draws_whole_screen_pixels]]: a pixel-grid source renders at whole screen pixels per source pixel from a snapped origin. Everything else may sub-pixel and is antialiased.
- A `const Array[PackedVector2Array]` built from nested array literals reads back garbage in Godot 4.7.2. I keep such a constant as a plain `Array` of arrays and build each `PackedVector2Array` from it at the read. A test caught it in volley #1638.
