---
name: pr
description: Writing a GitHub PR body (a one-line summary, up to five short bullets of what changed, optional notes for engine quirks or design calls, no test plan, no local aliases, flag new secrets). Read before writing a PR body or running `gh pr create`/`gh pr edit`. After `gh pr create`, link the PR to its Linear issue through the API, `closes` on the PR that finishes the issue. Stacked PRs become an official GitHub stack through `gh stack link`. Read the PR's mergeable state after create, after every push, and when a PR it is stacked on merges, and merge main in on a conflict. Reviewer-output mechanics live in the reviewers skill, not here.
---

# Writing a PR body

Tell a reviewer who was not in the conversation what changed, in as few words as they can scan.

Title: a bare conventional commit, `type: subject`. No `(sh-N)` scope, no `[Codename]` prefix, no `(draft)` or `[WIP]` (GitHub tracks PR state). `docs: per-limb equip design`, not `docs(sh-404): per-limb equip design (draft)`.

The body is a one-line summary of the change, then up to five short bullets, each naming one change as the reviewer would see it in the game or the codebase. A really small PR is the summary alone. A reason rides in a bullet when it fits in a few words; a longer one goes in the summary, the commit or the code. A manual follow-up or risk gets its own bullet when there is one. A gap the change itself opens, such as a new file nothing links to yet, is fixed in the PR and listed as a change.

When the work turned up something Josh would find interesting, an underlined `<ins>Notes</ins>` list closes the body: an engine bug or quirk with its reference, or a design decision worth his eye. Most PRs end at their bullets.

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

The deeper rationale (rejected alternatives, full reasoning) goes in the committed doc or the code, not the body. Detail flows to the most durable surface: commit subject, then body, then doc/code. When a PR ships a design or spike doc, the body points at it. Test each sentence: explaining the change (keep) or relitigating the decision (cut, it belongs in the doc)?

Cut: session history, rationale duplicating the issue AC, meta-commentary, a `## Test plan` or any verification checklist (the Ride covers it), file paths, counts, and lists of every item a change touched.

Tone: plain, short, professional sentences in the past tense and active voice, naming what the author did: "Folded the comments doc into `CODE_STYLE.md`", not "The comments doc was folded". No casual phrasing, no em dashes (use colons/commas), no AI-register words ("delve", "leverage", "robust"), no scope understatement ("small game").

References: the branch name carries the GitHub `#N`. That does not link the PR in Linear; link it by hand straight after `gh pr create` (see Linking below). Public surfaces use GitHub IDs; Linear IDs live on Linear (`feedback_public_surfaces_use_github_ids`). Why the branch is the number's only home: a `closes #N` verb hands GitHub the issue-close on merge, carrying the Linear issue to Closed against the manual-merge intent, and keeping every number in the branch makes that form one nobody reaches for.

## Linking the PR to its Linear issue

Link it straight after `gh pr create`, every time, through the Linear API, which sets the link kind. Get the issue's UUID (`uuid` from `mcp__linear__get_issue`), then:

```
curl -s https://api.linear.app/graphql -H "Content-Type: application/json" -H "Authorization: $LINEAR_API_KEY" \
  --data '{"query":"mutation { attachmentLinkGitHubPR(issueId: \"<uuid>\", url: \"<pr url>\", linkKind: closes) { success } }"}'
```

The Shuck team's automations move a linked issue on PR state: draft open to Dispatched, marked ready to Challenged, merged to Completed. The link kind (`GitLinkKind`, matching the UI picker) decides which of those fire:

- `closes` ("Resolves"): the PR that finishes the issue. A single-PR issue's PR, or the main PR of several (the one whose merge completes the work). Its merge moves the issue to Completed.
- `contributes` ("Contributes to"): every other PR of a multi-PR issue. It drives the open and ready moves; completing the issue stays with the `closes` PR.
- `links` ("Related to"): a reference; the issue's status stays where it is.

Every multi-PR issue carries exactly one `closes`: the PR whose merge finishes the work. To change a link's kind, delete the link (`attachmentDelete` with its attachment id) and run the mutation again with the new `linkKind`; a second link to the same URL is rejected as a duplicate. Linear applies the PR's current state when the link lands, so relinking an already-merged PR as `closes` moves the issue to Completed on the spot. Why: SH-560's two PRs both merged as `contributes` and the issue stayed in Challenged until #1316 was relinked as `closes` (2026-12-03).

Read the link back to confirm its kind (`attachments { nodes { url metadata } }` on the issue; `metadata.linkKind`), and read the issue's state after a merge to confirm it moved.

Links accumulate as the record of related work: every PR that touched the issue stays attached, closed and superseded ones included. `attachmentDelete` is for a genuinely mistaken link.

## Stacking PRs

When PRs build on each other, I make them an official GitHub stack with the `gh stack` extension (github/gh-stack, installed here), so GitHub shows and tracks them as one chain. I stack refactors and sweeps, whose PRs have nothing to play between them; feature slices go one at a time through the PR plan instead ([[feedback_feature_pr_decomposition]]). Pointing each PR's base at the branch below is only the start. I open each PR as a draft with `gh pr create --draft` as usual, then link them bottom to top: `gh stack link <bottom> ... <top>`. It takes PR numbers, branch names or PR URLs and needs no local tracking. A stack number as the first argument appends the rest to that existing stack. I read the stack back with `gh stack view` and give Josh the stack URL. Why: I had stacked SH-84's three folder PRs by base branch only, and Josh asked "did you not create a stack?", then "lik a offical gh stack". I ran `gh stack link 1424 1425`, which made stack #1426 (`https://github.com/shuck-dev/volley/stack/1426`), on 2026-12-06.

The extension also has `init`, `add`, `submit`, `sync`, `view`, `merge` and `rebase`; the docs are at https://gh.io/stacks. A stacked branch takes `main` by merge, as the next section describes, because the `commits` skill rules out rebasing. Merging the stack is Josh's call.

## Keeping the PR mergeable

I read the PR's mergeable state (`gh pr view <n> --json mergeable`) after `gh pr create`, after every push, and whenever a PR it is stacked on merges. `UNKNOWN` means GitHub is still computing it, so I read again shortly after. On `CONFLICTING`, I merge `origin/main` into the branch (`git fetch origin && git merge origin/main`, never a rebase, per the `commits` skill), resolve, commit, push, and read the state again until it reads `MERGEABLE`.

A branch stacked on a parent that squash-merged conflicts on the parent's own files even when the content is identical, because the squash commit shares no history with the parent's commits. I confirm the parent's content landed unchanged (`git diff <parent-commit> origin/main -- <files>` empty), then resolve those files by taking the branch's side (`git checkout --ours -- <files>`). Why: #1356 was stacked on #1354; when #1354 squash-merged, #1356 went `CONFLICTING` and Josh had to point it out (2026-12-05: "add to pr to check for conflicts").

Aliases: spell out Josh's zsh aliases on every public surface (body, commit, repo docs): `./.ci/run_gut.sh` not `ggut`, `git checkout -b` not `gcb`. A contributor or CI runner does not have them.

Secrets: if the diff adds a `pull_request*` (or post-PR `workflow_run`) workflow referencing `${{ secrets.* }}` beyond `GITHUB_TOKEN`, stop and flag it in the body and to Josh. Contributor PRs run workflows automatically, so a secret on that path is exfiltratable.

The challenge this skill describes is what a reviewer battle runs against: running that pass lives in [`battle`](../battle/SKILL.md). The memory branch for challenge-description discipline is [[feedback_pr_description_brevity]] under [[trunk_dev_cycle]].
