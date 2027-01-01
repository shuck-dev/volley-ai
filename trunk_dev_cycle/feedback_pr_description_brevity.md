---
metadata:
  node_type: memory
name: Keep challenge descriptions as short as possible
parent: feedback_pr_shape
description: "A PR title names the change in at most 50 characters, then ends with its GitHub issue number. The body of a PR with an issue ends with `Closes #N.`. The whole body takes at most 800 characters. A challenge body is a one-line summary, then up to five short past-tense bullets that each name one change, then an optional underlined Notes list for an engine quirk with its reference or a design decision Josh would find interesting. A reason rides in a bullet only when it fits in a few words. A PR that changes anything the player sees in the game, or a dev tool that draws something, carries at least one image of the change, a GIF when it animates, published in PR artifacts grouped by domain, each under one stable name. A push that changes the look of a picture is done once a fresh capture republishes its artifact as a new version, with a fresh GIF beside the stills when the change moves. An artifact with no changed picture stays as it is. The approve checks that every picture is still true and that a change that moves has its GIF. On a PR I did not author, such as a dependabot bump, I prepend a summary and bullets of my fixes above its body behind `---`."
type: feedback
originSessionId: 8ccd039c-e27c-4f2f-888a-5678ecd02dfd
---

I write a challenge body so Josh sees at a glance what changed. It has three parts, then the last line `Closes #N.` when the PR has an issue:

- **A one-line summary** of the change.
- **Up to five short bullets**, each naming one change as he would see it in the game or the codebase, in the past tense and active voice, naming what the author did ("Folded the comments doc into `CODE_STYLE.md`", not "The comments doc was folded"). A reason rides in the bullet only when it fits in a few words; a longer one goes in the summary, the commit or the code. A follow-up or risk gets its own bullet when there is one. A really small PR is the summary alone.
- **An optional underlined `<ins>Notes</ins>` list**, only when the work turned up something he would find interesting: an engine bug or quirk with its reference, or a design decision worth his eye. Most PRs have no Notes.

```
Moved the drag tests onto real mouse input through `Input`, as a player's mouse arrives.

- Sent each event once, in window space.
- Hid GUT's output panel during drag tests so it could not take the press.
- Added checks on the Kit grab and the denied release.
- Tied the purchase test's drift bound to the ball's own speed.

<ins>Notes</ins>
- The headless window is 64x64, stretched to 1920x1080; the old `push_input(..., true)` only worked because it skipped that transform.
- GUT draws its panel on CanvasLayer 128 even headless, so the Kit grab test had been passing without a grab.
```

**Why:** Josh reads every challenge, and he reads it to see what actually changed. A body that walks the diff one bullet per commit, or argues the why in every bullet, makes him dig for the change. Josh, 2026-12-04: "there should be a very short summary and the bullets should be concise and easy to read to see what actually changed and why, why does not go in the bullet unless really short", and on Notes, "optionally raise any further input like an engine bug with reference or specific design decision that might be interesting to me". When I then put Notes on all three PRs: "i said optionally". On tense: "should be past still as it is about doing", and "past tense is about what the author has done not the work".

**At most 800 characters.** I count the whole body: the summary, the bullets, the Notes and the `Closes #N.` line. When it runs over, the Notes go first, then the bullets, and reasons move into the doc or the code. On a PR I did not author, the limit covers only our part above the `---` line. Josh, 2026-12-27: "do well have a char lim on pr descs?", then "y" to 800. The number is my proposal, which he approved. #1807 went up at 1,187 characters and #1805 at 1,109, both taken over the limit by their Notes.

**A concise title.** The PR title names the change and nothing else, because it is the subject that lands on `main`. I keep the text before the issue number to 50 characters at most, type prefix included, and when, why and how go in the body. The title then ends with the GitHub issue number ([[feedback_public_surfaces_use_github_ids]]). Josh, 2026-12-26: "the pt titles are getting less consise" ("pt" is PR). The 50, the number left out of that count, and the move of when, why and how to the body are my reading, not his words. #1802 went up as `feat: have Sam finish the rallies under way when the game closes` (64), and its concise title is `feat: play rallies out between sessions #1444` (39 before the number).

**An image of any visible change.** When the PR changes anything the player sees in the game, its artifacts carry at least one cropped capture of the change. When the change moves (a tween, a turn, a pop, a shake, a number writing on), a GIF of the motion goes beside the stills. The images go on the PR in artifacts grouped by domain, each under one stable name ([[reference_github_pr_artifacts]]). A push that changes the look of a picture is done once a fresh capture of its head republishes that picture's artifact as a new version. On a change that moves, that version carries a fresh GIF. An artifact with no changed picture stays as it is. Before I approve, I check that every picture is still true and that a change that moves has its GIF. Josh reads the image in the PR, and it does not stand in for his playtest. Josh, 2026-12-15: "new rule, when making a ui change put an image in the pr", then "for animations you could do a gif". Josh, 2026-12-20, on PR #1728: "you didnt update artifect", then "why three different version 1s?". On #1728 I pushed about a dozen visual changes and re-approved after them. I refreshed the artifact twice, never after the final cog changes, and under three names. Josh then said "you did not include ani": the cog turns and leans as the bubble opens, and every version carried only stills. Josh, 2026-12-23, on PR #1780, whose dog catches a ball on screen: "1780 no artefact?". A dev tool PR that draws something carries an artifact too. Josh, 2026-12-28, on #1826 (chore: add a size ghost to the dev overlay): "no artefact for ghost?". Extending that to every dev tool that draws is my reading.

**My fixes on a PR I did not author.** When I push fix commits onto a dependabot bump or anyone else's PR, I add what I fixed to its body. A one-line summary and short bullets naming each fix go above the existing body, separated by `---`, so dependabot's release notes stay intact. The bullets keep the past tense and active voice. A later dependabot rebase can rewrite the body. I re-check the body after one. Josh, 2026-12-20, on volley PR #1726 (shellcheck-py 0.11.0.1 to 0.12.0.1), after I fixed the new shellcheck 0.12 warnings: "what did you fix", then "could you add that to pr desc?", then "remember that".

The full shape, with cuts and linking, lives in the `pr` skill. The image's capture and upload steps live in its `pictures.md`.
