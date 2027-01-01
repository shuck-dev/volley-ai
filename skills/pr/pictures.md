# Pictures on a PR

A PR that changes anything the player sees, or a dev tool that draws something, carries at least one picture of the change. These rules add to [SKILL.md](SKILL.md). [history.md](history.md) holds where they came from.

## Take it

1. **Use the layout capture tool from the tree that holds the PR's branch,** since it pictures the tree it sits in: `scripts/dev/capture/capture.sh --out build/layout-capture/<branch> --scenarios <name>`, run from that tree's root with `run_in_background: true`. Its `README.md` lists the scenarios. Crop to the changed area: use the crops it writes beside `full.png`, or `magick full.png -crop WxH+X+Y +repage crop.png`.
2. **When the change moves, add a GIF beside the stills:** a tween, a turn, a pop, a shake, a number writing on. `--frames N --frame-seconds S` writes `animation.gif` and `contact_sheet.png`. `--crop x,y,w,h --zoom K` crops and enlarges those two, never the stills. Give the GIF run `--out build/layout-capture/<branch>/gif`, because its `full.png` is taken before the scene settles and would replace the still. Copy `animation.gif` beside the stills to publish them together.
3. **Show the new thing as the player will use it,** never locked, hidden or covered. For an upgrade card, stage the save so the card is unlocked and its line shows. If its popup covers the line, add a second picture with the popup open.
4. **If no scenario stages that state,** stage it in a throwaway worktree and commit nothing.
5. **The picture is for Josh reading the PR.** It does not replace his playtest ([[feedback_visual_work_starts_from_reference]]).

## Publish it

6. **Pictures live in one pull request artifact,** never inline in the body. Write a short markdown report that shows each image, then run this from the folder that holds the images, with one `--attach` per file:

```
gh pr-artifact publish <pr url> --name "<name>" --body-file report.md --attach "<file>#<alt text>"
```

7. **The path in the report and in `--attach` must be the same:** `![alt](full.png)` with `--attach "full.png#alt"`. Otherwise the report keeps a broken link.
8. **Then read it back** with `gh pr-artifact view <artifact url> --json body --jq .body`. Every image link is a `github.com/user-attachments` URL.
9. **One name for the life of the PR,** chosen at the first publish. The same name adds a version, and a new name makes a second artifact. The name is letters and digits joined by a space, dot, underscore or dash. A comma fails. `gh pr-artifact edit --restore-version` brings back an old version.

## Keep it on the head

10. **A push that changes the look gets a fresh capture of that head,** GIF included if it moves, published under the same name. I do it in the same turn, before I report or approve again.
11. **When later pushes leave the look alone,** publish the same images again with `--commit <full head sha>`, on the final head and before the PR goes ready. GitHub marks the artifact outdated otherwise.
12. **Before that, check the images are still true.** Read the artifact's `commitOid` with `gh pr-artifact list <n> --commit all --json name,commitOid,updatedAt`, then read the commits after it for any that changed the look. The new tag replaces the old one, so this comes first.
13. **Afterwards, run the same `list`** and check that `commitOid` is the head.
14. **If the image files are gone,** `gh pr-artifact edit <pr> "<name>" --commit <full head sha>` should move the tag without them. It is untested, so check the PR page. A name works only for my own artifact. Anyone else's needs its number or URL.
