---
name: feedback_scene_work_is_joshs
description: "I can author and change scene files (.tscn/.tres) like any other file. The care point is Josh's open Godot editor: it holds its own copy of scenes and project settings, so after I change them on disk he may hit reload errors or the editor may overwrite my edit. FIRES when I am about to edit a .tscn, .tres, or project.godot."
metadata:
  parent: feedback_what_to_delegate
  node_type: memory
  type: feedback
  originSessionId: current
---

Scene work is mine to do, the same as scripts: adding nodes, building a UI, wiring exports, placing things in the venue. UI is built as nodes in the scene with scripts wired through `@export`, never constructed in code.

**Watch for reload errors.** Josh usually has the Godot editor open on the same checkout. After I change a `.tscn`, `.tres`, `project.godot`, or add a new `class_name` or autoload:
- Tell him which files changed so he can reload them; an open scene tab with unsaved changes can overwrite mine on save.
- A new autoload or `class_name` may need a full editor restart, not just Project, Reload Current Project (2026-11-29: reload left "UpgradeManager not declared"; quitting the editor fixed it).
- Run `godot --headless --import` after adding scripts or resources so the class cache and UIDs exist on disk, and check the headless editor parses clean.

**Why:** 2026-08-14 Josh kept scene authoring for himself. 2026-11-29 he reversed it: "change the rule, you can change anything just watch out for reload errs."
