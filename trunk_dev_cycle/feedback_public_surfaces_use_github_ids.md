---
name: feedback_public_surfaces_use_github_ids
description: "GitHub surfaces reference GitHub IDs; Linear IDs live on Linear. A PR title ends with its GitHub issue number and the body ends with `Closes #N.`. FIRES WHEN writing any public-facing text (PR title, PR body, commit message, branch name, comment, design doc heading) AND when a Linear SH-N appears in a draft heading for the open repo."
parent: feedback_pr_shape
node_type: memory
type: feedback
originSessionId: bed3f3f3-f3c4-4328-a4ef-01f91f897589
---

GitHub surfaces reference GitHub IDs (`#1076`, `Challenge #403`). Linear IDs (`SH-542`) live on Linear. The repo is open source; a reader of a public surface cannot follow a Linear ID, and Linear IDs are private workspace references.

**A PR names its GitHub issue in three places.** The branch name carries the number, the title ends with it (`feat: play rallies out between sessions #1444`), and the body ends with the line `Closes #1444.`, which makes GitHub show the link in the PR's sidebar. That line itself closes nothing because volley's auto-close setting is off. The GitHub issue closes when its Linear issue reaches Completed. A PR with no issue carries no number, and neither do branch commits. The `pr` skill (Title, References) holds the rule and the setting it rests on. Before the trial on #1802, the line was `Part of #N.`. Josh, 2026-12-26, on PR #1802, whose number was in the branch name only: "but issue number is not on title?", then "ok put part of at bottom".

This fires on every public surface: branch names, PR titles, PR bodies, commit messages, GitHub comments, code comments (`#N`, `godot#N`, `godot-proposals#N`, `todo: #N`), design doc headings in the open repo. In markdown that GitHub renders, I write a cross-repository reference in full (`godotengine/godot#N`, `godotengine/godot-proposals#N`) so that GitHub links it. The code-comments skill holds both shapes. Design docs in the public repo carry GitHub issue links in their frontmatter or first heading. When a brief depends on a Linear ID internally (e.g. dispatch label), use it there and translate before it reaches a public surface.
