---
name: pr
description: Write a GitHub PR title and body, open the PR, link it to its Linear issue and keep it mergeable. Read before writing a PR body or running `gh pr create` or `gh pr edit`. Every PR branches from main. After every push, run scripts/pr/watch-ci.sh in the background at once, unpiped, and read every check line. pictures.md, beside it, has the steps for the picture or GIF that a visible change needs. Reviewer output lives in the reviewers skill.
---

# Writing a PR

Tell a reviewer who was not in the conversation what changed, in as few words as they can scan.

**What to open.** When the change alters anything the player sees, or a dev tool that draws, read [pictures.md](pictures.md) too. [history.md](history.md) holds where each rule came from. I open it to change a rule or settle a doubtful case. Load `voice-technical` before writing the body.

```
Moved the drag tests onto real mouse input through `Input`, as a player's mouse arrives.

- Sent each event once, in window space.
- Hid GUT's output panel during drag tests so it could not take the press.
- Tied the purchase test's drift bound to the ball's speed.

<ins>Notes</ins>
- GUT draws its panel on CanvasLayer 128 even headless, so one grab test had been passing without a grab.

Closes #1444.
```

## Title

1. **A bare conventional commit that ends with the GitHub issue number:** `feat: play rallies out between sessions #1444`. A chore or sweep has no issue, so no number. No `(sh-N)`, `[Codename]`, `(draft)` or `[WIP]`.
2. **Up to 50 characters before the number,** type included. It names the change. When, why and how go in the body.
3. **A breaking change takes the bang** (`feat!:`), settings keys included, because the title is the commit that lands (`commits`, What goes in the subject).

## Body

4. **One line that sums up the change, then up to five short bullets,** each one change as a reviewer would see it. A really small PR is the line alone.
5. **Up to 800 characters in all,** Notes and `Closes` line included. Over that, cut the Notes first, then bullets, and move reasons to the doc or code. A performance cost stays (8).
6. **A reason goes in a bullet if it takes a few words.** A longer one goes in the summary, the commit or the code. Rejected alternatives go in the committed doc, and the body points at a design doc or spike that the PR ships.
7. **A manual follow-up or a risk gets its own bullet.** A gap the PR opens, such as a new file nothing links to, is fixed in the PR and listed.
8. **`<ins>Notes</ins>` only for what Josh would find interesting:** an engine quirk with its reference, a design decision worth his eye, or the measured or estimated performance cost of work moved between CPU and GPU, a new per-frame loop or a new shader ([[feedback_state_performance_cost]]). Most PRs have none.
9. **Keep a sentence that explains the change, and cut one that argues the decision again.** Leave out session history, reasons the issue already gives, talk about the PR itself, a test plan or checklist, file paths (apart from a doc the PR ships), counts, and lists of every item touched.
10. **Past tense, active voice, what the author did:** "Folded the comments doc into `CODE_STYLE.md`". Or what the code does now: "`SoulMoteField` launches motes to fixed ends as well as to the catcher". No casual phrasing, AI words ("delve", "leverage", "robust") or playing down the scope ("small game"). State what literally happens (`voice-technical`, Say what a thing literally does): "Gave soul a voice" becomes "Added sounds for soul", and "Taught `SoulMoteField` to" becomes "`SoulMoteField` launches".
11. **On a PR I did not author,** such as a dependabot bump, I put my summary line and bullets for my fixes above the original body, with `---` between. The original stays whole, and the 800 covers only my part. A dependabot rebase can rewrite the body, so I check it after one.

## References

12. **Where the PR has an issue, its GitHub number goes in the branch name, at the end of the title, and in the body's last line, `Closes #1444.`** For two issues: `#691 #692` in the title and `Closes #691 and closes #692.`
13. **The `Closes` line closes nothing,** because volley's GitHub setting "Auto-close issues with merged linked pull requests" is off. The line only shows the link in the sidebar. The GitHub issue closes when its Linear issue completes, which is expected. If the setting is ever turned on, the merge closes the GitHub issue, and that moves the Linear issue to Closed before its release.
14. **Linear IDs stay on Linear.** An engine issue is written in full, `godotengine/godot#N` or `godotengine/godot-proposals#N`, or GitHub will not link it.
15. **Aliases:** write commands out in full on every public surface, `./.ci/run_gut.sh` and not `ggut`, `git checkout -b` and not `gcb`.
16. **Secrets:** if the diff adds a `pull_request*` or post-PR `workflow_run` workflow that uses any `${{ secrets.* }}` but `GITHUB_TOKEN`, stop. Flag it in the body and to Josh, because contributor PRs run workflows by themselves and could leak it.

## Branching from main

17. **Every PR branches from `origin/main`,** never from another branch, whatever its state. Work that builds on an open PR waits in the plan until that PR merges ([[feedback_branch_from_main]], [[feedback_feature_pr_decomposition]]).
18. **Before a follow-on PR opens, diff each file it touches against main** (`git fetch origin && git diff origin/main -- <paths>`), and read every removed line. An edit over an old copy rolls back merged work with no conflict to show it.

## Linking the PR to its Linear issue

19. **Where the PR has an issue, link it straight after `gh pr create`, every time.** A chore or sweep has none, so it is not linked. Without the link, Linear moves nothing. Get the issue's UUID from `mcp__linear__RetrieveEntities`, then:

```
curl -s https://api.linear.app/graphql -H "Content-Type: application/json" -H "Authorization: $LINEAR_API_KEY" \
  --data '{"query":"mutation { attachmentLinkGitHubPR(issueId: \"<uuid>\", url: \"<pr url>\", linkKind: closes) { success } }"}'
```

| Link kind | For | Moves the issue |
|---|---|---|
| `closes` | The PR whose merge finishes the issue. Exactly one per issue | Draft to Dispatched, ready to Challenged, merged to Completed |
| `contributes` | Every other PR of that issue | The same, but never to Completed |
| `links` | A reference | Not at all |

20. **A PR that fixes a defect in a merged feature also links that feature's issue,** as `links`, so the regression can be traced.
21. **Read the link back** with the same curl and this query. `metadata.linkKind` holds the kind. Read the issue's state after the merge.

```
{"query":"{ issue(id: \"<uuid>\") { state { name } attachments { nodes { id url metadata } } } }"}
```

22. **To change a kind,** delete the link (`attachmentDelete` with its id) and link again, since a second link to one URL is refused. Linear applies the PR's state at once, so relinking a merged PR as `closes` completes the issue. Otherwise links stay, closed and superseded PRs included. Delete one only if it was a mistake.
23. **This link may go outside the Linear tools.** Other issue changes go through the tools, and a declined call goes to Josh. [[feedback_fall_back_to_linear_api]] lists the few exceptions.

## Keeping the PR mergeable

24. **It opens as a draft and stays one until the bot approval is on it** (the `zaphod-approved` label). Then I run `gh pr ready` in the same turn, once I have checked that each picture still shows the change truly (pictures.md, Keep it true). Josh merges by hand.
25. **Every `gh` call, link, commit and push here runs in the background** (`commits`, Running commands).
26. **After every push, straight away, run `/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh <n> <sha>` in the background,** with no sleep before it and no pipe after it. Read every check line and the exit code. Anything but `success`, `neutral` or `skipped` is a failure, whatever the mergeable line says. `MERGEABLE (BLOCKED)` is not a pass.
27. **Read the mergeable state after create and after every push** (`gh pr view <n> --json mergeable`, or the watch's last line). `UNKNOWN` means read again shortly.
28. **On `CONFLICTING`, or the watch's `conflicting:` line and exit 5,** merge main in (`git fetch origin && git merge origin/main`, never a rebase), resolve, commit, push and read again until it is `MERGEABLE`. Edits made by hand in the merge go to a reviewer in the same turn (`battle`, step 3).
29. **A push that changes the look of a picture is done once the new picture is on the PR** (pictures.md). An artifact with no changed picture stays as it is.

The review of a PR lives in [`battle`](../battle/SKILL.md). The memory behind this skill is [[feedback_pr_description_brevity]].
