---
name: pr
description: Writing a GitHub PR body (a bullet list of up to five, no changelog, no test plan, no local aliases, flag new secrets). Read before writing a PR body or running `gh pr create`/`gh pr edit`. After `gh pr create`, link the PR to its Linear issue through the API, `closes` on the PR that finishes the issue. Reviewer-output mechanics live in the reviewers skill, not here.
---

# Writing a PR body

Explain the change to a reviewer who was not in the conversation. Justify the work; do not recite the diff.

Title: a bare conventional commit, `type: subject`. No `(sh-N)` scope, no `[Codename]` prefix, no `(draft)` or `[WIP]` (GitHub tracks PR state). `docs: per-limb equip design`, not `docs(sh-404): per-limb equip design (draft)`.

The body is a bullet list, one sentence each: a single bullet for a really small PR, up to five otherwise. It covers what the PR does, why (only if non-obvious from the issue title), any manual follow-up or risk (only if present). No paragraphs, no subsections. Then stop.

The deeper rationale (rejected alternatives, full reasoning) goes in the committed doc or the code, not the body. Detail flows to the most durable surface: commit subject, then body, then doc/code. When a PR ships a design or spike doc, the body points at it. Test each sentence: explaining the change (keep) or relitigating the decision (cut, it belongs in the doc)?

Cut: session history, rationale duplicating the issue AC, meta-commentary, a `## Test plan` or any verification checklist (the Ride covers it), a bullet that walks the diff (counts, file paths, every exemption).

Tone: professional prose, complete sentences, past tense. No casual phrasing or fragments, no em dashes (use colons/commas), no AI-register words ("delve", "leverage", "robust"), no scope understatement ("small game").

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

Aliases: spell out Josh's zsh aliases on every public surface (body, commit, repo docs): `./.ci/run_gut.sh` not `ggut`, `git checkout -b` not `gcb`. A contributor or CI runner does not have them.

Secrets: if the diff adds a `pull_request*` (or post-PR `workflow_run`) workflow referencing `${{ secrets.* }}` beyond `GITHUB_TOKEN`, stop and flag it in the body and to Josh. Contributor PRs run workflows automatically, so a secret on that path is exfiltratable.

The challenge this skill describes is what a reviewer battle runs against: running that pass lives in [`battle`](../battle/SKILL.md). The memory branch for challenge-description discipline is [[feedback_pr_description_brevity]] under [[trunk_dev_cycle]].
