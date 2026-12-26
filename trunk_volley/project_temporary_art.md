---
name: project_temporary_art
description: "The game uses only PNGs; an SVG is source art only. Scenes, resources and code load `<name>.tmp.png`, and every .tmp.svg uses Godot's skip importer, so it is never imported as a texture nor shipped. I draw temporary art as `<name>.tmp.svg` in the final asset's location and export `<name>.tmp.png` beside it with rsvg-convert, at @2x the on-screen size, or at 1x for a nine-slice StyleBoxTexture piece. The project rule is volley's docs/process/art/tech-pipeline.md, Sprites, Temporary art. Drawn art replaces the PNG with a git mv to <name>.png that keeps the .import uid; resources reference art by uid, and a release check fails while any .tmp. asset (PNG or SVG) remains. FIRES when I am about to create, import or reference any art file (an .svg, a .png, a texture in a scene, theme or resource), when a feature needs art that does not exist, or when drawn art arrives."
metadata:
  parent: project_art_and_audio_assets
  node_type: memory
  type: project
---

When a feature needs art that does not exist yet, I make temporary art: a simple, flat SVG, exported to PNG at @2x the logical size with `rsvg-convert -w W -h H <name>.tmp.svg -o <name>.tmp.png`. The project-facing rule is in `docs/process/art/tech-pipeline.md`, Sprites, Temporary art.

**The game uses only PNGs; the SVG is source art.** Every `<name>.tmp.svg` uses Godot's skip importer: its `.import` file holds only `[remap]` and `importer="skip"`. Godot then never imports it as a texture, and it never ships in the build. A nine-slice `StyleBoxTexture` piece exports at 1x, because slice margins draw at texture pixel size. All other temporary art exports at @2x. The interface bar's SVGs in `assets/ui/interface_bar/` use the skip importer, and `resources/themes/daylight_theme.tres` references their PNGs.

**The `.tmp.png` suffix marks it, wherever it goes.** Temporary art is named `<name>.tmp.png` and sits in the final asset's location, with no `temp/` folder; its source sits beside it as `<name>.tmp.svg`. The marker is part of the filename, so a moved file still says it wants replacing. Main can carry temporary art; a release check fails the build while any `.tmp.` asset, PNG or SVG, is still referenced.

**The swap is a rename that keeps the uid.** Drawn art replaces the temporary file with `git mv <name>.tmp.png <name>.png`, keeping the `.import` file's uid, so every uid reference survives the swap. That works because resources reference art by uid, never by a string path; the upgrade icons became a `Texture2D` export for this reason.

**Why:** 2026-11-29, building upgrade icons for SH-620. Josh: "write somewhere all temp art is svg to png which you can add." PNG keeps temporary art on the same path as final art, so the @2x rule answers resolution the same way. 2026-12-06, Josh: "can we do .tmp.png so that if files are moved we always know they should be replaced?", then "go", then "and do same for the svgs?" (PR `chore/tmp-png-temp-art`).

2026-12-09, building the interface bar, I wrote that flat vector UI pieces reference their `.tmp.svg` directly as the texture (golden commit a6a2794). That was a wrong turn. Josh: "we dont use svgs in game". The bar now draws from PNGs exported from skip-imported SVGs, and SVG-to-PNG is the single rule.

2026-12-10, I made the feeder's catalogue art and in-court sprite without reading this node, and the sprite first went out at 1x. It now ships at @2x, 160x224 shown at `Sprite2D` scale 0.5. Josh: "the temp sprite think should already be in memory". The `dandori` skill now names the art need and points here.

2026-12-20, on PR #1728, I drew the settings cog as `settings_cog.tmp.svg` and `settings_cog_shadow.tmp.svg`, imported both as textures and loaded the SVGs straight into the scene. I never opened this node or the pipeline doc, because the description fired only on a missing-art need and I was placing a texture. Josh: "where is cog png?", then "you should have memory or docs saying png goes in game". The description now fires on any art file I create, import or reference, and `feedback_scene_work_is_mine` and the `gdscript-implementer` definition point here.

**How to apply:** I write the skip-importer `<name>.tmp.svg.import` (`[remap]`, then `importer="skip"`) in the final location first, then author `<name>.tmp.svg` beside it, so an open editor never imports the source ([[feedback_godot_fold_needs_reimport]]). I export `<name>.tmp.png` beside it at @2x (a 96 px node ships a 192 px PNG), or at 1x for a nine-slice piece. Then I run `godot --headless --path . --import`, reference the PNG by its uid, and say in the PR that it is temporary art. The upgrade icon slot is 30×30 on screen, so the existing 72 px icons are already above @2x.
