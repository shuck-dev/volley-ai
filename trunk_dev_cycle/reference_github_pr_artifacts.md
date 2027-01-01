---
name: reference_github_pr_artifacts
description: "The GitHub pull request artifact, `gh pr-artifact` from the `github/gh-pr-artifact` extension, is where the images of a PR's visible change live. I publish with `gh pr-artifact publish <pr url> --name \"<name>\" --body-file report.md --attach \"<file>#<alt text>\"`, one `--attach` per file, from the folder that holds the images, and `report.md` references each image by the same path as its `--attach`. Pictures are grouped into artifacts by domain, the part of the game they show, each under one stable name chosen at its first publish. The same name adds a version, a new name creates another artifact. A push that changes the look of a picture gets a fresh capture. An artifact with no changed picture stays as it is, even where GitHub marks it outdated, once I have checked its pictures are still true. The name allows letters, digits and space, dot, underscore or dash, no comma. The inline body image via `scripts/pr/attach-image` is retired. The pr skill's pictures.md carries the procedure."
metadata:
  parent: feedback_pr_shape
  node_type: memory
  type: reference
---

The `pr` skill's `pictures.md` (Publish it, Keep it true) carries the procedure. This node holds the mechanics and the corrections behind them.

**The images of a PR's visible change live in GitHub pull request artifacts, grouped by domain.** I publish each artifact with the `github/gh-pr-artifact` extension, a public-preview feature, one `--attach` per file:

```
gh pr-artifact publish <pr url> --name "<name>" --body-file report.md --attach "<file>#<alt text>"
```

`report.md` references each image by the same path as its `--attach`, or the link stays broken. I run
`publish` from the folder that holds the images, so both say `full.png`, then check the saved report's
image links (the `pr` skill's `pictures.md`, Then read it back). Josh, 2026-12-23, on PR #1773: "only the second pic loads on artefact".

**One artifact per domain, each under one stable name I choose at its first publish.** Pictures of one part of the game share an artifact, its GIF included, and another part gets a separate one. On #1908 the two upgrade cards are one artifact, and the HUD with Helping Hand turned on is another. Josh, 2027-01-01, on #1908: "new rule you don't need to update artefacts that don't change and each artefact should be separate", then "like artefact grouped by domain so not every needs to be single". That a domain is the part of the game shown, and that a GIF goes with its stills, is my reading.

`publish` creates or updates by name. The same name adds a new version, a new name creates another artifact. Every refresh of an artifact republishes under its first name. Josh, 2026-12-20, on PR #1728: "why three different version 1s?", where three names held versions of the same bubble.

**The name is letters and digits joined by a space, dot, underscore or dash, no comma.** A comma fails the publish, as "Volume settings bubble, final" did.

**An artifact is updated when one of its pictures changes, and left alone otherwise.** Each version is tagged with one commit, and GitHub marks the
artifact "outdated" once the head moves past it. Josh asked about that mark on 2026-12-23, on PR #1773: "why is artefact oudated?". I then republished unchanged images on each final head, which his 2027-01-01 rule above ends. The mark alone is no reason to publish. I find the tagged commit with `gh pr-artifact list <n> --commit all --json name,commitOid,updatedAt` and read the commits after it. If one changed what a picture shows, I capture it again and republish its artifact. On a change that moves, the artifact carries `animation.gif` beside the stills. Josh, 2026-12-20, on PR #1728: "you didnt update artifect", then "you did not include ani".

**The inline body image is retired.** The old method uploaded each file to the volley LFS proxy with `scripts/pr/attach-image` and pasted a markdown line in the body. It is gone. Artifacts are the one place the images live. Josh, 2026-12-20: "pr skill should be updated new method is to use artefacts", then "there should be a memory for gh artefacts".
