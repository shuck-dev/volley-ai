# Where the pr rules came from

`SKILL.md` and `pictures.md` hold the rules in use. This file holds why each one exists: the full text of the skill as it stood on 2027-01-01, with Josh's words, the PRs and what each rule corrects. Where the two differ, the rules in use win. Open this file to change a rule, settle a doubtful case or bring back a rule that was cut. A new rule goes in the file that owns it as one short line, and its source and examples go here.

The split is part of SH-814 (Shorter Skills). Claude Code keeps the first 5,000 tokens of a skill after compaction, and this one had grown to 3,853 words. A check of its 126 instructions found 9 that the first draft had lost or changed, and the 4 that mattered were put back. On 10 cases with 35 planted faults, scored without knowing which version each review used, two reviewers with the short version caught 65 of 70 and two with this text caught 61. Neither raised a false alarm on the clean cases. The cases' author had seen this skill's description beforehand.

## Changes since

- **An artifact with no changed picture is left alone, and pictures are grouped into artifacts by domain.** Josh, 2027-01-01, while Gru published pictures on #1908 (feat!: let Sam play alone first): "new rule you don't need to update artefacts that don't change and each artefact should be separate", then straight after: "like artefact grouped by domain so not every needs to be single". Gru's reading, not Josh's words: a domain is the part of the game the pictures show, a GIF goes with its domain's stills, an artifact GitHub marks outdated stays while its pictures are true, and the check that they are true stays. Corrects: #1908, where two upgrade cards and Helping Hand turned on went up in one artifact, and the same three images were published again after a one-line docs commit only to move the artifact onto the new head. This replaces two rules in the text below: one artifact per PR, and republishing unchanged images on the final head, which came from Josh's "why is artefact oudated?" on #1773. The step that moved the tag with `gh pr-artifact edit --commit` went with them.

- **A GIF of something that switches shows the whole cycle,** from fully off, to on, to fully off, and starts on the resting state. Josh, 2027-01-01, on #1909 (feat: light halos for Helping Hand): "gif does not capture full off". The whole cycle and the resting start are Gru's reading, not Josh's words. Corrects: #1909's GIF, which began mid-flicker and never showed the halo going off.

## The skill before it was split

Writing a GitHub PR body (a one-line summary, up to five short bullets of what changed, optional notes for engine quirks or design calls, an image of any visible change, published as a pull request artifact under one stable name and republished after every push that changes the look and on the final head before the PR goes ready, with a GIF beside the stills when the change moves, no test plan, no local aliases, flag new secrets, and on a PR I did not author, such as a dependabot bump, my fixes prepended above its body behind `---`). On a PR with an issue, the title ends with the GitHub issue number and the body's last line links the issue with "Closes", which itself closes nothing while volley's auto-close setting is off. Read before writing a PR body or running `gh pr create`/`gh pr edit`. After `gh pr create`, link the PR to its Linear issue through the API, `closes` on the PR that finishes the issue. Every PR branches from main, and work that builds on an open PR waits in the plan and starts from main once that PR has merged. Before opening a follow-on PR, diff each touched file against main and read every removed line. After every push, run scripts/pr/watch-ci.sh in the background straight away, with no sleep before it, no sleep loop and no pipe after it, and read every check line and its exit code. Read the PR's mergeable state after create and after every push, and merge main in on a conflict. Reviewer-output mechanics live in the reviewers skill, not here.

# Writing a PR body

Tell a reviewer who was not in the conversation what changed, in as few words as they can scan.

Title: a bare conventional commit that ends with the PR's GitHub issue number, `type: subject #N`: `feat: play rallies out between sessions #1444`. A PR with no issue (a chore or sweep) carries no number. No `(sh-N)` scope, no `[Codename]` prefix, no `(draft)` or `[WIP]` (GitHub tracks PR state). `docs: per-limb equip design`, not `docs(sh-404): per-limb equip design (draft)`. PRs are squash-merged, so the title is the commit subject that lands: a breaking change takes the bang here (`feat!:`), settings keys included at minor severity, per the commits skill (What goes in the subject).

The title is concise: it names the change and nothing else. I keep the text before the issue number to 50 characters at most, type prefix included, and when, why and how go in the body. Before: `feat: have Sam finish the rallies under way when the game closes` (64). After: `feat: play rallies out between sessions #1444` (39 before the number). Josh, 2026-12-26: "the pt titles are getting less consise" ("pt" is PR). The 50, the number left out of that count, and the move of when, why and how to the body are Gru's reading, not Josh's words. Corrects: #1802, which went up with the 64-character title.

The body is a one-line summary of the change, then up to five short bullets, each naming one change as the reviewer would see it in the game or the codebase. A really small PR is the summary alone. A reason rides in a bullet when it fits in a few words; a longer one goes in the summary, the commit or the code. A manual follow-up or risk gets a separate bullet when there is one. A gap the change itself opens, such as a new file nothing links to yet, is fixed in the PR and listed as a change. On a PR with an issue, the body's last line is `Closes #N.` (References below).

The whole body takes at most 800 characters: the summary, the bullets, the Notes and the `Closes #N.` line together. When it runs over, the Notes go first, then the bullets, and reasons move into the doc or the code. On a PR I did not author, the limit covers only our part above the `---` line. Josh, 2026-12-27: "do well have a char lim on pr descs?", then "y" to 800. The number is Gru's proposal, approved by Josh. Corrects: #1807 at 1,187 characters and #1805 at 1,109, both taken over the limit by their Notes.

When the work turned up something Josh would find interesting, an underlined `<ins>Notes</ins>` list follows the bullets: an engine bug or quirk with its reference, a design decision worth his eye, or the measured or estimated performance cost of a change that moved work between CPU and GPU, added a per-frame loop, or added a shader ([[feedback_state_performance_cost]]). Most PRs have no Notes.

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

When I push fix commits onto a PR I did not author (a dependabot bump, or anyone else's PR), I add what I fixed to the PR body. I prepend a one-line summary and short bullets naming each fix above the existing body, separated by `---`. The original body, such as dependabot's release notes, stays intact below it. The bullets follow the Tone below: past tense, active voice. A later dependabot rebase can rewrite the body. I re-check the body after one. Josh, 2026-12-20, on volley PR #1726 (the shellcheck-py bump): "what did you fix", then "could you add that to pr desc?", then "remember that". Corrects: #1726's fixes for the new shellcheck 0.12 warnings, pushed with dependabot's body unchanged.

```
Cleared the three warnings shellcheck 0.12 adds, so lint passes on the new pin.

- Fed the commit message to the sign-off check's `grep -q` through `<<<` instead of a pipe (SC2337).
- Switched the capture script's two `cp -r` calls to `cp -R`, which POSIX fully defines (SC2336).

---

Bumps [shellcheck-py](https://github.com/ryanrhee/shellcheck-py) from 0.11.0.1 to 0.12.0.1.
```

When a PR changes anything the player sees in the game, its pull request artifact carries at least one image of the change. A dev tool PR that draws something, such as a dev overlay, carries one too. Josh, 2026-12-28, on #1826 (chore: add a size ghost to the dev overlay): "no artefact for ghost?". Extending that to every dev tool that draws is Gru's reading. I capture it with the layout capture tool (`scripts/dev/capture/capture.sh` in volley, under Xvfb, `--out build/layout-capture/<branch>`) and crop to the changed area. When the change moves (a tween, a turn, a pop, a shake, a number writing on), a GIF of the motion goes beside the stills. `--frames N --frame-seconds S` writes `animation.gif` and `contact_sheet.png`, and `--crop x,y,w,h --zoom K` crops each frame to the change and enlarges it. I publish the images as the PR's one artifact (below). A push that changes the look is done once a fresh capture of the pushed head has republished the artifact under its name. On a change that moves, that capture includes a fresh GIF of the motion. I do both in the same turn as the push, before I report it or re-approve. The image is for Josh reading the PR, and it sits beside his playtest rather than replacing it ([[feedback_visual_work_starts_from_reference]]). Josh, 2026-12-15: "new rule, when making a ui change put an image in the pr", then "for animations you could do a gif". Josh, 2026-12-20: "pr skill should be updated new method is to use artefacts".

The picture shows the new thing in the state the player will use it in, never locked, hidden or covered. For an upgrade card, I stage the capture's save so the new card is unlocked and its line is visible. When the card's popup would cover the line, I add a second picture with the popup open. When no capture scenario stages that state, I stage it in a throwaway worktree and commit nothing. Josh, 2026-12-23, on PR #1773: "for artefact dont see new nodes as locked". Corrects: #1773's first picture, the whole board with both new cards as padlocks, which showed nothing of the change.

Each image or GIF goes on the PR as a GitHub pull request artifact, the one place it lives. The old inline body image via `scripts/pr/attach-image` to the LFS proxy is retired. I write a short markdown report that references each image by the same path I give `--attach`. I run `publish` from the folder that holds the images, so the report's `![alt](full.png)` and `--attach "full.png#<alt text>"` match. Then I publish it with the `github/gh-pr-artifact` extension, a public-preview feature, with one `--attach` per file:

```
gh pr-artifact publish <pr url> --name "<name>" --body-file report.md --attach "<file>#<alt text>"
```

The tool swaps a reference for the uploaded file only when the two paths are the same. Otherwise the reference stays as a broken link, and the real image lands at the end of the report. After publishing, I read the saved report with `gh pr-artifact view <artifact url> --json body --jq .body` and check that every image link is a `github.com/user-attachments` URL. Josh, 2026-12-23, on PR #1773: "only the second pic loads on artefact". Corrects: that report said `full.png` while `--attach` had `build/layout-capture/.../full.png`.

A PR's images live in one artifact under one stable name, which I choose at the first publish. `publish` creates or updates by name. The same name adds a new version, and a new name creates a separate artifact. Every refresh therefore republishes under that first name. `gh pr-artifact edit --restore-version` brings back an earlier version. The name is words of letters and digits (`[\p{L}\p{N}]`) joined by a space, dot, underscore or dash. A comma fails the publish, as "Volume settings bubble, final" did.

**The artifact's newest version sits on the PR's head.** Each version is tagged with one commit, and GitHub marks the artifact "outdated" once the head moves past it. A push that changes the look gets a fresh capture (above). When later pushes leave the look alone, I republish the same images under the same name with `--commit <full head sha>`, on the final head and before I mark the PR ready. On a change that moves, the newest version carries `animation.gif` beside the stills. Josh, 2026-12-23, on PR #1773: "why is artefact oudated?".

Before I republish the same images, I read the artifact's current `commitOid` with `gh pr-artifact list <n> --commit all --json name,commitOid,updatedAt`. I then read the commits after it, to confirm that none of them changed the look. I do this first because the new tag replaces the old one, and `commitOid` then no longer shows which commit the images were captured at. After the republish, I run the same `list` and confirm that `commitOid` is the head. If the image files are no longer on disk, `gh pr-artifact edit <pr> "<name>" --commit <full head sha>` moves the tag without them, according to its help. A name works there only for my own artifact, and anyone else's needs its number or URL. I have not tested that this clears GitHub's "outdated" mark, so I check the PR page after it.

Josh, 2026-12-18, on PR #1663: "put both gifs on pr, try the new github artifact thing". Josh, 2026-12-20, on PR #1728: "you didnt update artifect", then "why three different version 1s?", then "you did not include ani". Corrects: #1669's GIFs, attached only inline through `attach-image`, which drew Josh's "did you add in artefacts?". Also #1728, where about a dozen visual pushes and a re-approval after them refreshed the artifact twice, never after the final cog changes. Its images went to three artifacts at version 1: "Volume settings panel", "Volume settings bubble" and "Volume settings bubble final". The cog turns and leans as the bubble opens, and every version carried only stills.

The deeper rationale (rejected alternatives, full reasoning) goes in the committed doc or the code, not the body. Detail flows to the most durable surface: commit subject, then body, then doc/code. When a PR ships a design or spike doc, the body points at it. Test each sentence: explaining the change (keep) or relitigating the decision (cut, it belongs in the doc)?

Cut: session history, rationale duplicating the issue AC, meta-commentary, a `## Test plan` or any verification checklist (Josh's playtest covers it), file paths, counts, and lists of every item a change touched. A visible change's image stays: it shows the change, as the bullets do.

Tone: prose follows `voice-technical` (load it before writing the body); the PR body adds past tense and active voice naming what the author did: "Folded the comments doc into `CODE_STYLE.md`", not "The comments doc was folded". It also keeps out casual phrasing, AI-register words ("delve", "leverage", "robust"), scope understatement ("small game") and any thing given a human attribute as a figure of speech: code taught ("Taught `SoulMoteField` to"), soul given a voice, a sound told as its source acting. A bullet states what the author did or what the code or sound does now: "`SoulMoteField` launches motes to fixed ends as well as to the catcher", "Added sounds for soul", "Played a bubbling build over a consolidating ball's one-second shake" (`voice-technical`, Say what a thing literally does).

References: the branch name carries the GitHub issue number, the title ends with it, and the body ends with the line `Closes #1444.`, which makes GitHub show the link in the PR's sidebar. The line itself closes nothing. Linear completes the issue through its separate link (Linking the PR to its Linear issue, below), and the GitHub issue closes with it. A PR that covers two issues takes both numbers in the title (`#691 #692`), and its last line reads `Closes #691 and closes #692.`, because GitHub needs the verb before each number. The two-issue form is Gru's reading, not Josh's words.

**The `Closes` line rests on one GitHub setting.** Josh turned off "Auto-close issues with merged linked pull requests" for volley on 2026-12-26. #1802 then ended with `Closes #1444.` as a trial. It merged that day, and #1444 stayed open. #1805 merged on 2026-12-27 at 14:02:43 UTC. Linear moved SH-675 to Completed and #1444 closed, both at 14:02:45, and GitHub records no pull request as the closer. A GitHub issue that closes as its Linear issue completes is therefore expected, not a fault. That Linear's GitHub sync closes it is Gru's inference from the timing. So is the reason #1802 left #1444 open: it was linked `contributes` and completed nothing. If the setting is ever turned back on, `Closes` closes the GitHub issue on merge, which carries the Linear issue to Closed before its release. Before the trial, the line was `Part of #N.`. Josh, 2026-12-26, on #1802: "issue not liking on pr" ("liking" is linking), then "but issue number is not on title?". Gru proposed the number in the title and "Part of #N" in the description, and Josh answered "y does part of work?", then "ok put part of at bottom". Corrects: #1802, whose issue number was in the branch name only.

None of these links the PR in Linear; link it by hand straight after `gh pr create` (see Linking below). Public surfaces use GitHub IDs; Linear IDs live on Linear (`feedback_public_surfaces_use_github_ids`). In markdown that GitHub renders, such as this body, write an engine issue or proposal in full: `godotengine/godot#N` or `godotengine/godot-proposals#N`. GitHub autolinks only `owner/repo#N`.

## Linking the PR to its Linear issue

Before each Bash call here I ask whether it is a quick read. `gh pr create`, `gh pr edit`, every other `gh` call, the Linear link curl, the commit and the push are not, so each goes out with `run_in_background: true` (the `commits` skill, Running commands). Josh, 2026-12-20: "you still run stuff in foreground and i get this prompt" ([[feedback_background_long_commands]]).

Link it straight after `gh pr create`, every time, through the Linear API, which sets the link kind. Get the issue's UUID from `mcp__linear__RetrieveEntities`, then:

```
curl -s https://api.linear.app/graphql -H "Content-Type: application/json" -H "Authorization: $LINEAR_API_KEY" \
  --data '{"query":"mutation { attachmentLinkGitHubPR(issueId: \"<uuid>\", url: \"<pr url>\", linkKind: closes) { success } }"}'
```

The Shuck team's automations move a linked issue on PR state: draft open to Dispatched, marked ready to Challenged, merged to Completed. The link kind (`GitLinkKind`, matching the UI picker) decides which of those fire:

- `closes` ("Resolves"): the PR that finishes the issue. A single-PR issue's PR, or the main PR of several (the one whose merge completes the work). Its merge moves the issue to Completed.
- `contributes` ("Contributes to"): every other PR of a multi-PR issue. It drives the open and ready moves; completing the issue stays with the `closes` PR.
- `links` ("Related to"): a reference; the issue's status stays where it is.

**A PR that fixes a defect in an already-merged feature links the feature's source issue too**, so the regression can be traced. I run the same mutation a second time with the source issue's UUID and `linkKind: links`, which leaves that issue's status where it is. Josh, 2026-12-26, asked whether to keep the rule "A fix PR links its source issue": "y on both". Corrects: PR #668 (2026-05-14) fixed the zero paddle return angle that SH-316 shipped and never linked SH-316, so the regression could not be traced.

Every multi-PR issue carries exactly one `closes`: the PR whose merge finishes the work. To change a link's kind, delete the link (`attachmentDelete` with its attachment id) and run the mutation again with the new `linkKind`; a second link to the same URL is rejected as a duplicate. Linear applies the PR's current state when the link lands, so relinking an already-merged PR as `closes` moves the issue to Completed on the spot. Why: SH-560's two PRs both merged as `contributes` and the issue stayed in Challenged until #1316 was relinked as `closes` (2026-12-03).

Read the link back to confirm its kind (`attachments { nodes { url metadata } }` on the issue; `metadata.linkKind`), and read the issue's state after a merge to confirm it moved.

Links accumulate as the record of related work: every PR that touched the issue stays attached, closed and superseded ones included. `attachmentDelete` is for a genuinely mistaken link.

This link and a bulk move Josh asked me to script (`scripts/linear/close_released.py`) are the two issue changes I send outside the Linear tools. Every other issue change goes through the tools, and a declined tool call goes to Josh ([[feedback_fall_back_to_linear_api]]).

## Branching from main

Every PR branches from `origin/main`, never from another branch, whether that branch is merged, open or unpushed. We work trunk-based. Work that builds on an open PR waits in the plan, and starts from `main` once that PR has merged. This holds for feature slices, refactors and sweeps alike ([[feedback_branch_from_main]], [[feedback_feature_pr_decomposition]]). The `git-guards.py` hook denies a branch created from any other start point. Why: on 2026-12-06 I stacked SH-84's folder PRs by base branch, then linked them as a `gh stack` (#1426) that wanted rebases once I merged `main` into its bottom branch, so I unstacked it. On 2026-12-21 I cut #1744 from #1716's branch before #1716 squash-merged, and after the squash #1744 listed #1716's 44 original commits among its 55. Josh: "we need a hook to ban that, is this trunk based". Corrects: a PR based on another PR's branch, which needs rebases once `main` merges into the bottom of the stack, and carries the base's commits after a squash.

A follow-on PR carries every line its base PR merged. Before I open it, I diff each file it touches against `origin/main` (`git fetch origin && git diff origin/main -- <paths>`). I read every removed line and check that I meant it to go. An edit made over a copy from before the base PR's last commits rolls those commits back with no conflict to show it. Corrects: volley PR #1668's first commit, written over a `soul_mote_field.gd` that predated the base PR's last commits (2026-12-18). It rolled back main's triangle-strip trail, the "single precision" wording and a hoisted allocation. Only code-quality caught it, by asking why the trail primitive changed.

## Keeping the PR mergeable

A draft cannot merge, so the challenge stays draft only until the bot APPROVE lands on it. Once the bot approval is on the PR (the `zaphod-approved` label present), I switch it ready with `gh pr ready` in the same turn, so the watch-merge flow can land it. Josh still merges by hand; ready is not the merge. Josh, 2026-12-20: "once a pr is zaphod-approved ... it can be switched to ready". Replaces the old "Josh flips it ready" rule (the `commits` skill, Push and merge).

After every push, I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh <n> <sha>` in the background for the pushed sha, straight after the push with no lead-in sleep of any length, since it waits for that sha's runs itself ([[feedback_background_long_commands]]). Its notification lists each check's conclusion and ends on the mergeable state. If the PR conflicts with main, the watch stops with a `conflicting:` line and exit 5, which is a failure to act on. I run it with no pipe after it, and I read its whole output: every check line and its exit code. A pipe hides both. Any check not `success`, `neutral` or `skipped` is a failure, whatever the last lines or the mergeable line say. `MERGEABLE (BLOCKED)` is not a pass. Corrects: `watch-ci.sh ... | grep -v ... | tail -4` on #1577 (2026-12-13), which showed two passing checks while lint and text-checks had failed ([[feedback_verify_state_by_reading_ground_truth]]). I read the PR's mergeable state (`gh pr view <n> --json mergeable`) after `gh pr create`, and after every push from that notification. `UNKNOWN` means GitHub is still computing it, so I read again shortly after. On `CONFLICTING`, I merge `origin/main` into the branch (`git fetch origin && git merge origin/main`, never a rebase, per the `commits` skill), resolve, commit, push, and read the state again until it reads `MERGEABLE`. Hand edits made in that resolve are a new diff, so a reviewer goes out on them in the same turn, however small they are (the `battle` skill, step 3). Corrects: a PR left `CONFLICTING` unnoticed after a push (#1356, 2026-12-05).

Aliases: spell out Josh's zsh aliases on every public surface (body, commit, repo docs): `./.ci/run_gut.sh` not `ggut`, `git checkout -b` not `gcb`. A contributor or CI runner does not have them.

Secrets: if the diff adds a `pull_request*` (or post-PR `workflow_run`) workflow referencing `${{ secrets.* }}` beyond `GITHUB_TOKEN`, stop and flag it in the body and to Josh. Contributor PRs run workflows automatically, so a secret on that path is exfiltratable.

The challenge this skill describes is what a reviewer battle runs against: running that pass lives in [`battle`](../battle/SKILL.md). The memory branch for challenge-description discipline is [[feedback_pr_description_brevity]] under [[trunk_dev_cycle]].
