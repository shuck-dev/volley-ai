---
name: feedback_dismiss_approve_before_changing
description: "When I decide to change a PR that carries a bot APPROVE, I dismiss that approval before I write the change, through the bot-review workflow's DISMISS verdict. Then I re-battle and re-fire the verdict on the new head. The ruleset's dismiss-stale-reviews-on-push clears the approval only once the push lands, which leaves the PR reading approved mid-change. When the merge queue kicks a PR for failed checks, I dismiss its approval in the same turn and tell Josh why it was kicked. FIRES WHEN I decide to change a PR whose bot review is APPROVE, and when the merge queue removes a PR."
metadata:
  node_type: memory
  parent: feedback_verdict
  type: feedback
---

When I decide to change a PR that carries a bot APPROVE, I dismiss that approval before I write the
change. Then I write it, re-battle the new range and re-fire the verdict on the new head
([[feedback_re_battle]], [[feedback_approve_is_the_rebattle_verdict]]). The ruleset's
dismiss-stale-reviews-on-push clears the approval only once the push lands. Until then the PR still
reads approved, and Josh can merge it without the change.

I dismiss through the bot-review workflow's DISMISS verdict, in the background
([[feedback_background_long_commands]]):

    gh workflow run bot-review.yml -f pr=<n> -f event=DISMISS -f body="..."

I always write the body. In a sentence or two, it says what is wrong with the approved version and so
why it is changing, under the same rules as an approval's body (the `battle` skill's `approved.md`,
rule 1). Josh, 2027-01-02, on the dismissal of #1918: "dismiss desc does not say why". Corrects: that
dismissal's body, "The conclusion is changing."

The workflow dismisses only
`volley-reviewer[bot]`'s APPROVED reviews and hides each one as outdated. PR #1526 added the verdict
and has merged, so the workflow runs from main. I go through the workflow because a PreToolUse hook
blocks my writes to the comments and reviews endpoints, so a
`gh api -X PUT .../reviews/<id>/dismissals` from my session never reaches GitHub. I read the
approval state with `gh pr view <n> --json reviews`. If I put the PR back to draft instead, then
`bot-withdraw-approval.yml` withdraws the approval by itself (the `battle` skill's `approved.md`, Moved back to draft).

Josh, 2026-12-12: "new rule, remove bot review approve if changes are being made". Corrects: #1516
merged on its bot APPROVE while a follow-up refactor (1399723a) was still being written, so the
refactor missed the merge.

**A kick from the merge queue dismisses the approval too.** When the queue removes a PR for failed
checks, I dismiss its bot approval in the same turn, in the background, with the reason in the body:

    gh workflow run bot-review.yml -f pr=<n> -f event=DISMISS -f body="..."

I hear of the kick and its reason from `scripts/pr/watch-merge.sh`. In a new session on an approved
PR, I start it with `WATCH_SINCE` set to the UTC time of the current bot approval, such as
`2026-12-23T11:00:00Z`, so it still reports a kick from while nothing was watching. I tell Josh it was kicked and
why, fix the cause, send the new diff to a reviewer ([[feedback_re_fan_only_on_scope_change]]) and
approve again on the new head. If the failure needs no change, such as a flaky test, I approve the
same head again once the check passes. The queue tests the PR combined with the latest main, so it can
fail a PR whose own checks are green. A kick is expected. A missed kick is the fault. A removal with
no failed check, such as Josh taking the PR out himself, keeps the approval.

Josh, 2026-12-23: "merge kick queue is fine i just want you to know about it", then "also if kicked
we coud remove zaphod review". Corrects: that day the queue kicked #1765 at 11:21, 11:58 and 12:00
for `failed_checks`. I missed all three, and told Josh the PR was fine to merge with its old approval
still on it.
