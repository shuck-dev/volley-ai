---
name: reference_layout_capture_tool
description: "The layout capture tool, `scripts/dev/capture/capture.sh` in the volley repo (dev-only, from PR #1472), screenshots UI scenarios on Xvfb with a throwaway XDG_DATA_HOME and writes layout.json measurements in 1920x1080 canvas units. I run it without a per-run go from Josh, and before showing him any UI layout I capture it and measure alignment with `--query`. A PR's captures go to `--out build/layout-capture/<branch>` in the volley tree, where `watch-merge.sh` deletes them on merge. The artifact of a PR with a visible change carries a cropped capture of the change, a GIF when it animates (the pr skill's pictures.md). Scenario and crop names live in the tool's README."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: reference
  verified: 2026-12-26
---

When I need to see or measure UI, I run `scripts/dev/capture/capture.sh` in the volley repo, with `run_in_background: true` ([[feedback_background_long_commands]]). A capture is standing-permission, and so is a Carnival playtest. Any other behaviour playtest is not ([[feedback_playtesting_is_joshs]]). The wrapper runs `xvfb-run` with a throwaway `XDG_DATA_HOME`, so the game draws off Josh's screen and his save stays untouched. Only the wrapper gives that guarantee. The runner underneath swaps the save onto in-memory storage, but autoload startup can still re-save the real file before the swap. I therefore start every capture through `capture.sh`.

    scripts/dev/capture/capture.sh [--out DIR] [--scenarios a,b] [--size WxH]... [--overlay] [--query SELECTOR]... [--compare GIT_REF]

- One process runs per scenario and size. Output lands under `build/layout-capture` unless `--out` names a directory.
- A PR's captures go to `--out build/layout-capture/<branch>`, which I run from the root of the volley tree I work in. `--out` resolves against the working directory. The branch name keeps its slash, so `feature/1419-feeder-dial` captures land in `build/layout-capture/feature/1419-feeder-dial`. When the PR merges, `scripts/pr/watch-merge.sh` in volley-ai deletes that folder in the main tree and the PR's worktree. Captures therefore stay in the volley tree, where the post-merge cleanup finds them, rather than the session scratchpad. `build/` is gitignored in volley. Josh, 2026-12-10, on my screenshots: "do you auto clean your images?" then "should go into post merge clean hook".
- A PR that changes the UI carries a crop of the change in its artifacts, which are grouped by domain ([[reference_github_pr_artifacts]]). When the change moves, the run's `animation.gif` goes beside the stills, from `--frames N --frame-seconds S` with `--crop x,y,w,h --zoom K` on the changed area, which also writes `contact_sheet.png`. I publish it with `gh pr-artifact`. After every push that changes the look of a picture, I capture the head again and republish that picture's artifact under its first name. The `pr` skill's `pictures.md` (Take it, Keep it true) has the steps.
- Each run writes `full.png`, crops of named nodes, and `layout.json`.
- `layout.json` carries each node's rect and content rect. Per direct child, it adds the gaps to the content rect and a Label's glyph top and baseline. Every measurement is in 1920x1080 canvas units at any window size.
- `--query SELECTOR` matches a node name, a path relative to the venue, or a glob over either. I measure alignment with it rather than eyeballing a screenshot.
- `--compare GIT_REF` captures that ref in a temporary worktree and writes `before`, `after` and `compare`.
- `--overlay` draws the outlines into the images. `LayoutOverlay.attach(host)` in `scripts/dev/layout/` draws rects red, stylebox content rects green and text boxes blue.

The scenario names and the cropped nodes are in `scripts/dev/capture/README.md`. I read them there because they change with the UI. Every release export excludes `scripts/dev/*`. Only the WebDev preset keeps it. It is on main since PR #1472.

- [[project_capture_grows_into_prod_playtest]]: the scenarios grow into a playtest option shipped in production builds, so I keep scenario data and staging free of dev-only dependencies.
