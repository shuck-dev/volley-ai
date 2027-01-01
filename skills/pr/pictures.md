# Pictures on a PR

A PR that changes anything the player sees, or a dev tool that draws something, carries at least one picture of the change. These rules add to [SKILL.md](SKILL.md). [history.md](history.md) holds where they came from.

## Take it

1. **Use the layout capture tool from the tree that holds the PR's branch,** since it pictures the tree it sits in: `scripts/dev/capture/capture.sh --out build/layout-capture/<branch> --scenarios <name>`, run from that tree's root with `run_in_background: true`. Its `README.md` lists the scenarios. Crop to the changed area: use the crops it writes beside `full.png`, or `magick full.png -crop WxH+X+Y +repage crop.png`.
2. **When the change moves, add a GIF beside the stills:** a tween, a turn, a pop, a shake, a number writing on. A GIF of something that switches starts on its resting state and shows the whole cycle, from fully off, to on, to fully off. `--frames N --frame-seconds S` writes `animation.gif` and `contact_sheet.png`. `--crop x,y,w,h --zoom K` crops and enlarges those two, never the stills. Give the GIF run `--out build/layout-capture/<branch>/gif`, because its `full.png` is taken before the scene settles and would replace the still. Copy `animation.gif` beside the stills of its domain to publish them together (6).
3. **Show the new thing as the player will use it,** never locked, hidden or covered. For an upgrade card, stage the save so the card is unlocked and its line shows. If its popup covers the line, add a second picture with the popup open.
4. **If no scenario stages that state,** stage it in a throwaway worktree and commit nothing.
5. **The picture is for Josh reading the PR.** It does not replace his playtest ([[feedback_visual_work_starts_from_reference]]).

## Publish it

6. **Pictures live in pull request artifacts grouped by domain,** the part of the game they show, never inline in the body. Pictures of one domain share an artifact, its GIF included, and each domain gets a separate one: two upgrade cards in one, the HUD with Helping Hand on in another. For each artifact, write a short markdown report that shows its images, then run this from the folder that holds them, with one `--attach` per file:

```
gh pr-artifact publish <pr url> --name "<name>" --body-file report.md --attach "<file>#<alt text>"
```

7. **The path in the report and in `--attach` must be the same:** `![alt](full.png)` with `--attach "full.png#alt"`. Otherwise the report keeps a broken link.
8. **Then read it back** with `gh pr-artifact view <artifact url> --json body --jq .body`. Every image link is a `github.com/user-attachments` URL.
9. **Each artifact keeps one name for the life of the PR,** named for its domain at its first publish. The same name adds a version, and a new name makes another artifact. The name is letters and digits joined by a space, dot, underscore or dash. A comma fails. `gh pr-artifact edit --restore-version` brings back an old version. `edit` takes a name only for my own artifact. Anyone else's needs its number or URL.

## Keep it true

10. **A push that changes the look of a picture gets a fresh capture of it on that head,** GIF included if it moves. I publish its artifact again under the same name, with that artifact's unchanged pictures beside it, since a new version replaces the whole content. I do it in the same turn, before I report or approve again.
11. **An artifact with no changed picture stays as it is** when later commits move the head, even where GitHub marks it outdated.
12. **Before I leave a picture or publish it again unchanged, I check it is still true.** I read each artifact's `commitOid` with `gh pr-artifact list <n> --commit all --json name,commitOid,updatedAt`, then read the commits after it for any that changed what its pictures show. I do this before every approval and before the PR goes ready. A new version's tag replaces the old one, so the check comes before the publish.
13. **After a publish, run the same `list`** and check that the artifact's `commitOid` is the head I captured.
