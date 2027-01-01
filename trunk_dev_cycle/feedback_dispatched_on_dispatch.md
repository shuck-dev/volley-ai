---
name: feedback_dispatched_on_dispatch
description: "Lane triggers: a Shuck automation sets an issue to Ready when it enters a cycle, so I leave Ready to it and report a moved issue as Ready; I move an issue to Dispatched on the go to start it; draft PR -> Dispatched and ready PR -> Challenged fire via Shuck PR automations once the PR is LINKED (manual link, GitHub-facing branches); merging a PR linked `closes` moves the issue to Completed through the team automation, a `contributes` PR's merge does not (the pr skill's Linking section); once a Carnival's release is deployed and verified in prod, I move every Completed issue to Closed; other status edits need Josh's confirm"
metadata: 
  node_type: memory
  parent: feedback_before
  type: feedback
  originSessionId: 7fc36157-6757-4cbe-bc3b-75bbebf242bf
---

The Volley lane is Triage → Vault → Ready → Dispatched → Challenged → Completed → Closed (forward only, `docs/lane-semantics.md`). Two states sit off the lane: Retired, where a dropped issue goes before I archive it ([[feedback_retire_and_archive_a_dropped_issue]]), and Duplicate. Each transition has a concrete trigger; the triggers are the thing to get right, not just the order.

The Shuck PR automations drive the two middle moves, but only on a PR Linear has LINKED to the issue. Branches are GitHub-facing (no `SH-N`), so the link is made by hand once the PR is up (GraphQL `attachmentLinkGitHubPR`, see [[feedback_public_surfaces_use_github_ids]]). Link the PR, then the state follows. A PR that fixes a defect in an already-merged feature links the feature's source issue too (the `pr` skill, Linking the PR to its Linear issue).

- **Ready** = the issue sits in a cycle. A Shuck team automation sets an issue to Ready when it enters a cycle. On a cycle move I leave Ready to the automation, and I report the moved issue as Ready. Josh, 2026-12-19, after I moved SH-797 into the current cycle and said it was still Vault: "issues that go into cycle get set to ready automatically you should also know this". SH-797 read Ready right after the move.
- **Dispatched** = work has started. I move the issue there myself on the go to start it, in one save with the current cycle and Josh as the assignee, unless someone else holds it ([[feedback_starting_an_issue_moves_it_in]]); the draft PR automation (draft PR open -> Dispatched) then finds it already there.
- **Challenged** = the PR is marked ready-for-review (automation: PR open/ready -> Challenged). Not a merge state.
- **Completed** = merged. The team automation moves merge to Completed, but only on a PR linked `closes`; link the finishing PR that way (the `pr` skill). An issue whose PRs all merged as `contributes` completes when its finishing PR is relinked as `closes` (the `pr` skill has the steps). The PR body's `Closes #N.` line is a separate thing: it shows the link on GitHub, and itself closes nothing while volley's auto-close setting is off. The GitHub issue closes when its Linear issue reaches Completed (the `pr` skill, References).
- **Closed** = released to production via the cycle release carnival, which is itself the regression test. Once the Carnival's release is deployed to production and verified there, I move every Completed issue to Closed ([[feedback_carnival_scope_since_last_release]]). A PR merge never reaches Closed. See `docs/lane-semantics.md` (Forward only).

**Why:** Two corrections. 2026-04-24: I dispatched Hornfels on SH-240 and left it at Ready; Josh: "should be in progress." 2026-05-28 on SH-434 Anteater 2: with both PRs open I said I'd "move the issues toward Challenged when the PRs merge"; Josh: "challenged means pr is up, is this not a memory?" I had Challenged as a post-merge state when it means PR-open. The lane order was documented but the per-state triggers were not stated sharply, so I mismapped merge.

**How to apply:**
- On the go to start an issue, I move it in as [[feedback_starting_an_issue_moves_it_in]] says. The organiser links the PR after it opens; the Shuck PR automations handle ready->Challenged. Merging a PR linked `closes` moves the issue to Completed through the team automation. A `contributes` PR's merge does not. The `pr` skill's Linking section has the link kinds.
- Once a Carnival's release is deployed and verified in prod, I move every Completed issue to Closed. Josh makes every other status move.
