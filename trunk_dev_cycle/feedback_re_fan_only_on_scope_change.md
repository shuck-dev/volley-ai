---
name: Every diff pushed to an open PR gets a reviewer, the full set only on a scope change
description: "Every diff I push to an open PR gets a reviewer on the new range, in the same turn as the push. That includes mechanical fixes and hand edits made while resolving a merge from main. A small diff gets one path-matched reviewer. The full path-matched set goes out again only when the push changes scope. A PR that has merged gets no review. FIRES WHEN I push to a PR that already had its battle, and when I am about to tell Josh a change was too small to review."
metadata:
  node_type: memory
  parent: feedback_re_battle
  type: feedback
  originSessionId: 56ba4a44-e553-4f5c-bd77-714693445ba7
---

Every diff I push to an open PR gets a reviewer on the new range, in the same turn as the push. That includes mechanical fixes and hand edits made while resolving a merge from main. A small diff only means the reviewer finishes quickly. Size and scope set how many reviewers go out, and the least is one.

Josh, 2026-12-23, on PR #1765: "alway send review on diff, small just means minion will be quick". Corrects: on #1765 I pushed a two-line rename, made while merging main in, onto an approved PR and told Josh it was too small to send for another review. Earlier that day #1767 merged with no review of a hand-written conflict resolution, a new autoplay staging step in `scenario_stager.gd`.

**The review is for an open PR.** If the PR merges first, I drop the review. Josh, 2026-12-23: "if merged dont", after I sent a reviewer over #1767's diff once it had merged. A change pushed straight to main in volley-ai or office has no PR, and it keeps its battle ([[feedback_ai_repo_commits_to_main]]).

Josh has not said whether a merge from main with no hand edits needs a reviewer.

## When the full set goes out again

A push that changes scope sends every path-matched reviewer whose surface it touches. Corrects: on PR #1641 (2026-12-16) a behaviour-changing push left its reviewers for later. A scope change is:

- New module, class, public API surface, or signal.
- New architectural shape (a refactor that moves responsibilities).
- New behaviour or tunable a player or designer would notice.
- A fix that changes math, ordering, or invariants (not just naming or formatting).

## When one reviewer is enough

A small diff that leaves the scope alone gets one path-matched reviewer, scoped to the new range:

- Comment compression / one-line vs multi-line.
- Adding `uid=` anchors to .tres files.
- Dropping unused enum values or dead code.
- Renaming a local variable, adjusting whitespace, gdformat passes.
- Updating a test to match a recent behaviour change without changing production.
- Follow-up nits the prior reviewers already raised.

The full set has a real cost. Each dispatch consumes a turn, and a PR with long iteration cycles once ended up with 20 or more reviews when the decision moments were two or three. One scoped reviewer keeps that cost low and still reads every diff.

## The verdict is the bot synthesis review, never a manual stamp

The verdict exists only when a reviewer agent has reviewed and I have posted the round's bot synthesis review. **Never fake a verdict by hand.** Josh, 2026-05-15: "approved is only re-apply on a review, a signal not a checkbox." A faked verdict lies about the signal source. After a pushed diff, I re-earn the verdict through that diff's review and a new synthesis review.

## How to apply at dispatch time

After each diff pushed to an open PR I ask what is in the new range that no reviewer has read. I send that range to one path-matched reviewer, or to every lane it touches when it changes scope. A new PR's first review follows the `battle` skill (When to battle).
