---
name: feedback_subsystems_get_their_own_scene
description: "A node that brings its own children, materials or sub-resources, and that could serve more than one host, is authored as its own scene under the matching scenes/ folder (effects, hud, entities) and instanced by its host. A host scene holds its own structure and instances of such subsystems, not their internals. FIRES WHEN adding a scripted node with a subtree or sub-resources to a .tscn, planning a unit that adds one, or reviewing one."
metadata:
  node_type: memory
  type: feedback
  parent: project_godot_engine_patterns
---

**I author a node subsystem as its own scene, and its host instances it.** When a node brings its own children, materials or sub-resources, and it could serve more than one host, I give it a `.tscn` of its own under the matching `scenes/` folder: `scenes/effects/`, `scenes/hud/`, `scenes/entities/` and so on. Effects, drawers and widgets are such subsystems.

**A host scene holds its own structure and instances of its subsystems.** The subsystem's internals live in the subsystem's scene: its child drawers, its `ShaderMaterial` sub-resources, its shader and texture `ext_resource` lines.

**Why:** on volley PR #1663 I built the soul mote field inline in `scenes/court.tscn`. It was a scripted `Node2D` with three `MultiMeshInstance2D` drawers, three `ShaderMaterial` sub-resources and its shader and texture `ext_resource` lines. The next PR needs the same field for the shop's purchase motes. Josh, 2026-12-18: "you added the sharder to the court, you think that is the right place?", then "yes do that also think about how we can avoid that in future". I moved it to `scenes/effects/soul_mote_field.tscn`, which the court instances. Two rounds of godot-scene and architecture review had passed the inline version. Corrects: the soul mote field inlined in `court.tscn` on #1663.

**How to apply:** when dandori plans a unit that adds a node subsystem, its recon names the subsystem's scene home along with its fix surface. The `godot-scene` reviewer flags a scripted node with its own subtree or sub-resources added inline to a host scene. The `architecture` reviewer weighs whether such a subsystem should be a reusable scene.
