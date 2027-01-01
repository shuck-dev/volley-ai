---
name: reference_github_pr_artifacts
description: "The GitHub pull request artifact, `gh pr-artifact` from the `github/gh-pr-artifact` extension, is where the images of a PR's visible change live. I publish with `gh pr-artifact publish <pr url> --name \"<name>\" --body-file report.md --attach \"<file>#<alt text>\"`, one `--attach` per file, from the folder that holds the images, and `report.md` references each image by the same path as its `--attach`. One artifact per PR under one stable name chosen at the first publish. The same name adds a version, a new name creates a second artifact. The newest version sits on the PR's head. A push that changes the look gets a fresh capture. Otherwise I republish the same images with `--commit <full head sha>` on the final head before the PR goes ready. The name allows letters, digits and space, dot, underscore or dash, no comma. The inline body image via `scripts/pr/attach-image` is retired. The pr skill's pictures.md carries the procedure."
metadata:
  parent: feedback_pr_shape
  node_type: memory
  type: reference
---

The `pr` skill's `pictures.md` (Publish it, Keep it on the head) carries the procedure. This node holds the mechanics and the corrections behind them.

**The images of a PR's visible change live in one GitHub pull request artifact.** I publish it with the `github/gh-pr-artifact` extension, a public-preview feature, one `--attach` per file:

```
gh pr-artifact publish <pr url> --name "<name>" --body-file report.md --attach "<file>#<alt text>"
```

`report.md` references each image by the same path as its `--attach`, or the link stays broken. I run
`publish` from the folder that holds the images, so both say `full.png`, then check the saved report's
image links (the `pr` skill's `pictures.md`, Then read it back). Josh, 2026-12-23, on PR #1773: "only the second pic loads on artefact".

**One artifact per PR, under one stable name I choose at the first publish.** `publish` creates or updates by name. The same name adds a new version, a new name creates a second artifact. Every refresh republishes under that first name. Josh, 2026-12-20, on PR #1728: "why three different version 1s?".

**The name is letters and digits joined by a space, dot, underscore or dash, no comma.** A comma fails the publish, as "Volume settings bubble, final" did.

**The newest version sits on the PR's head.** Each version is tagged with one commit, and GitHub marks the
artifact "outdated" once the head moves past it. A push that changes the look gets a fresh capture. Otherwise
I republish the same images with `--commit <full head sha>` on the final head before I mark the PR ready. Josh, 2026-12-23, on
PR #1773: "why is artefact oudated?". I check with `gh pr-artifact list <n> --commit all --json name,commitOid,updatedAt`. On a change that moves, that version carries `animation.gif` beside the stills. Josh, 2026-12-20, on PR #1728: "you didnt update artifect", then "you did not include ani".

**The inline body image is retired.** The old method uploaded each file to the volley LFS proxy with `scripts/pr/attach-image` and pasted a markdown line in the body. It is gone. The artifact is the one place the images live. Josh, 2026-12-20: "pr skill should be updated new method is to use artefacts", then "there should be a memory for gh artefacts".
