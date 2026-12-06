---
name: project_temporary_art
description: "Temporary art is named <name>.tmp.png and lives in its final location, so the marker travels with the file. I draw it as `<name>.tmp.svg` beside it and export a @2x PNG (rsvg-convert). Drawn art replaces it with a git mv to <name>.png that keeps the .import uid; resources reference art by uid, and a release check fails while any .tmp. asset (PNG or SVG) remains. FIRES when a feature needs art that does not exist, or when drawn art arrives."
metadata:
  parent: trunk_volley
  node_type: memory
  type: project
---

When a feature needs art that does not exist yet, I make temporary art: a simple, flat SVG, exported to PNG at @2x the logical size with `rsvg-convert -w W -h H <name>.tmp.svg -o <name>.tmp.png`. The project-facing rule is in `docs/process/art/tech-pipeline.md`, Sprites, Temporary art.

**The `.tmp.png` suffix marks it, wherever it goes.** Temporary art is named `<name>.tmp.png` and sits in the final asset's location, with no `temp/` folder; its source sits beside it as `<name>.tmp.svg`. The marker is part of the filename, so a moved file still says it wants replacing. Main can carry temporary art; a release check fails the build while any `.tmp.` asset, PNG or SVG, is still referenced.

**The swap is a rename that keeps the uid.** Drawn art replaces the temporary file with `git mv <name>.tmp.png <name>.png`, keeping the `.import` file's uid, so every uid reference survives the swap. That works because resources reference art by uid, never by a string path; the upgrade icons became a `Texture2D` export for this reason.

**Why:** 2026-11-29, building upgrade icons for SH-620. Josh: "write somewhere all temp art is svg to png which you can add." PNG keeps temporary art on the same path as final art, so the @2x rule answers resolution the same way. 2026-12-06, Josh: "can we do .tmp.png so that if files are moved we always know they should be replaced?", then "go", then "and do same for the svgs?" (PR `chore/tmp-png-temp-art`).

**How to apply:** author `<name>.tmp.svg` in the final location, export `<name>.tmp.png` beside it at @2x (a 96 px node ships a 192 px PNG), run `godot --headless --path . --import`, reference the PNG by its uid, and say in the PR that it is temporary art. The upgrade icon slot is 30×30 on screen, so the existing 72 px icons are already above @2x.
