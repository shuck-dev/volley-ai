---
name: feedback_scene_work_is_mine
description: "I can author and change scene files (.tscn/.tres) like any other file, even while Josh has them open: his editor no longer saves on run or on focus loss, so it offers a reload instead of overwriting. The care point left is a tab with unsaved changes, and reload errors. FIRES when I am about to edit a .tscn, .tres, or project.godot."
metadata:
  parent: feedback_what_to_delegate
  node_type: memory
  type: feedback
  originSessionId: current
---

Scene work is mine to do, the same as scripts: adding nodes, building a UI, wiring exports, placing things in the venue. UI is built as nodes in the scene with scripts wired through `@export`, never constructed in code. A texture I place in a scene is a PNG: before I create or import any art file, I read [[project_temporary_art]] (2026-12-20, PR #1728's settings cog went in as its `.tmp.svg` source).

**Editing while his editor is open.** Josh usually has the Godot editor open on the same checkout. Since 2026-12-02 his **Editor Settings, Run, Auto Save, Save Before Running** is off, and since 2026-12-09 his save on focus loss is off too ([[feedback_editor_resaves_over_switched_branch]]). The editor writes an open scene back to disk only when he saves it. When I change a scene on disk, the editor offers to reload it, so I no longer ask him to close tabs first.
- What can still overwrite me is a tab with unsaved changes that he then saves. Read the file on disk right before editing it, and read the diff before committing, so his newer edits are built on, never lost.
- Tell him which files changed so he picks "Reload from disk". "Ignore external changes" saves his copy over mine.
- A scene saved while the editor held an older script can carry stale properties (2026-12-01: `top_y = null`, an old `ray_count` default). Drop those lines before committing. An editor write of the current file in its own form (a property dropped at its default) I commit as its own commit on the current branch ([[feedback_editor_resaves_over_switched_branch]]).

**Watch for reload errors.** After I change a `.tscn`, `.tres`, `project.godot`, or add a new `class_name` or autoload:
- A new autoload or `class_name` may need a full editor restart, not just Project, Reload Current Project (2026-11-29: reload left "UpgradeManager not declared"; quitting the editor fixed it).
- Run `godot --headless --import` after adding scripts or resources so the class cache and UIDs exist on disk, and check the headless editor parses clean.

**Why:** 2026-08-14 Josh kept scene authoring for himself. 2026-11-29 he reversed it: "change the rule, you can change anything just watch out for reload errs." 2026-12-02, after his editor overwrote my venue edits several times by saving on run, he turned Save Before Running off: "update docs for can edit scene without save overwrite now."
