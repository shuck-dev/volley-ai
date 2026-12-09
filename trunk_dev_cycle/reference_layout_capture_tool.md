---
name: reference_layout_capture_tool
description: "The layout capture tool, `scripts/dev/capture/capture.sh` in the volley repo (dev-only, from PR #1472), screenshots UI scenarios on Xvfb with a throwaway XDG_DATA_HOME and writes layout.json measurements in 1920x1080 canvas units. I run it without a per-run go from Josh, and before showing him any UI layout I capture it and measure alignment with `--query`. Scenario and crop names live in the tool's README."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: reference
---

When I need to see or measure UI, I run `scripts/dev/capture/capture.sh` in the volley repo. A capture is standing-permission, and a behaviour playtest is not ([[feedback_playtesting_is_joshs]]). The wrapper runs `xvfb-run` with a throwaway `XDG_DATA_HOME`, so the game draws off Josh's screen and his save stays untouched. Only the wrapper gives that guarantee. The runner underneath swaps the save onto in-memory storage, but autoload startup can still re-save the real file before the swap. I therefore start every capture through `capture.sh`.

    scripts/dev/capture/capture.sh [--out DIR] [--scenarios a,b] [--size WxH]... [--overlay] [--query SELECTOR]... [--compare GIT_REF]

- One process runs per scenario and size. Output lands under `build/layout-capture` unless `--out` names a directory.
- Each run writes `full.png`, crops of named nodes, and `layout.json`.
- `layout.json` carries each node's rect and content rect. Per direct child, it adds the gaps to the content rect and a Label's glyph top and baseline. Every measurement is in 1920x1080 canvas units at any window size.
- `--query SELECTOR` matches a node name, a path relative to the venue, or a glob over either. I measure alignment with it rather than eyeballing a screenshot.
- `--compare GIT_REF` captures that ref in a temporary worktree and writes `before`, `after` and `compare`.
- `--overlay` draws the outlines into the images. `LayoutOverlay.attach(host)` in `scripts/dev/layout/` draws rects red, stylebox content rects green and text boxes blue.

The scenario names and the cropped nodes are in `scripts/dev/capture/README.md`. I read them there because they change with the UI. `scripts/dev/*` is excluded from every export. The tool arrived in PR #1472 on `chore/layout-capture-tools`, and until that merges it exists only on that branch.
