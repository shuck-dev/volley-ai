---
name: project_godot_engine_patterns
description: "Branch: how to write code correctly within Godot/GDScript, its constraints, quirks, and idioms. Four sub-branches: scene authoring (authored rest transforms, subsystems as their own scenes, real bounds over Node2D scale, the UID alphabet), rendering (the Compatibility renderer, whole screen pixels for pixel grids, 2D shaders), GDScript idioms (`@abstract` classes for interfaces, autoloads read directly, exports, setup() asserts, a packed-array constant quirk, a Slider drag lost on hide) and the toolchain (the local engine source and addon gate on a bump, fold reimport and the stale editor cache, editor writes sorted into stale saves and normalisations). Distinct from godotiq tooling and from gameplay/canon."
metadata:
  node_type: memory
  type: project
  parent: trunk_volley
  originSessionId: e473c2e1-e0c5-42cf-be21-266863354c95
---

Working correctly within the Godot engine and GDScript: the patterns and idioms Volley uses to work with Godot's constraints. Descend here when writing or structuring engine-level code. Its sub-branches:

- [[project_scene_authoring]]: how I author a `.tscn`. Nodes rest where the scene puts them, a node subsystem gets its own scene, bounds are resized rather than scaled, and a hand-written UID uses Godot's alphabet.
- [[project_rendering]]: how Volley draws. The Compatibility renderer and what would move us off it, whole screen pixels for pixel-grid sources, and where 2D shaders come from.
- [[project_gdscript_idioms]]: the GDScript idioms. `@abstract` classes for interface contracts, autoloads read directly, clustered exports, asserts on `setup()` arguments, the packed-array constant quirk, and the slider that drops a drag on hide without `drag_ended`.
- [[project_toolchain]]: the engine and editor as tools. The pinned engine source and the addon gate on a bump, reimport after a fold and the stale editor cache, and the editor's writes into tracked files.
