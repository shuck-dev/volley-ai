---
name: project_scene_authoring
description: "Branch: how I author a Godot scene. A node's resting transform set in the scene, a node subsystem as its own instanced scene, a change inside an instance made in the child scene, real bounds resized in place of Node2D scale, and a hand-written UID in Godot's alphabet."
metadata:
  node_type: memory
  type: project
  parent: project_godot_engine_patterns
---

How I author a `.tscn`: where its nodes rest, what gets a scene of its own, how its bounds are sized and how a hand-written UID is formed. Descend here before adding or reviewing a node in a scene. Its leaves:

- [[feedback_scene_nodes_rest_where_authored]]: a scene-authored node rests at a transform set in the scene, and code moves it from that rest read in `_ready`. Only a runtime-instanced node takes its whole transform from code.
- [[feedback_subsystems_get_their_own_scene]]: a node that brings its own children, materials or sub-resources, and could serve more than one host, is its own scene under the matching `scenes/` folder, instanced by its host. A host scene holds its own structure and instances, not their internals.
- [[feedback_change_the_child_scene_itself]]: a change inside an instanced scene goes in the child scene, or on the instance's root. Export drops an override on a node inside the instance when the scene has no `[editable path]` line for it.
- [[feedback_no_node2d_scale]]: I resize the real bounds for layout and collision; Node2D scale is for rendering transforms.
- [[reference_godot_uid_alphabet]]: a hand-written UID uses `a`-`y` and `0`-`8` and fits a signed 64-bit int; I encode a random 62-bit int.
