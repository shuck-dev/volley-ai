---
name: project_toolchain
description: "Branch: the Godot engine and editor as tools. The local 4.7.2 source that grounds engine claims and the addon gate on an engine bump, the reimport after a fold and the stale editor filesystem cache, and the editor's writes sorted into stale saves and normalisations."
metadata:
  node_type: memory
  type: project
  parent: project_godot_engine_patterns
---

The engine and editor as tools: which Godot version Volley runs and where its source sits, the `.godot/` caches that do not travel with a commit, and what the editor writes into tracked files. Descend here when grounding an engine claim, moving Godot versions, folding work across worktrees or reading an editor-written diff. Its leaves:

- [[reference_godot_engine_source]]: the 4.7.2 engine source at ~/gamedev/godot, pinned to the build; ground engine claims in it. An engine bump waits until every committed addon supports the new version.
- [[feedback_godot_fold_needs_reimport]]: work merged in from another worktree needs `godot --headless --import` before GUT means anything. A save that drops `uid=` means a stale editor filesystem cache, which I rebuild with the editor closed. A hand-written import file waits on an import.
- [[feedback_editor_resaves_over_switched_branch]]: I sort each editor write. A stale save from another branch I restore. A normalisation of the current file I commit as its own commit on the current branch, never leaving it out. A silent save over my edit I trace to two editor settings and answer with Reload from disk. Focus rescans and imports, and saves nothing. Opening the project with a window re-saves `project.godot` and drops any default-valued line, so I write only non-default values there. A default-valued pin that already landed I leave for the editor to strip.
