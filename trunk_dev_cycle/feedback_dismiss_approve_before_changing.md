---
name: feedback_dismiss_approve_before_changing
description: "When I decide to change a PR that carries a bot APPROVE, I dismiss that approval before I write the change, through the bot-review workflow's DISMISS verdict. Then I re-battle and re-fire the verdict on the new head. The ruleset's dismiss-stale-reviews-on-push clears the approval only once the push lands, which leaves the PR reading approved mid-change. FIRES WHEN I decide to change a PR whose bot review is APPROVE."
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

    gh workflow run bot-review.yml -f pr=<n> -f event=DISMISS

The body is optional and defaults to "Changes requested". The workflow dismisses only
`volley-reviewer[bot]`'s APPROVED reviews and hides each one as outdated. PR #1526 added the verdict
and has merged, so the workflow runs from main. I go through the workflow because a PreToolUse hook
blocks my writes to the comments and reviews endpoints, so a
`gh api -X PUT .../reviews/<id>/dismissals` from my session never reaches GitHub. I read the
approval state with `gh pr view <n> --json reviews`.

Josh, 2026-12-12: "new rule, remove bot review approve if changes are being made". Corrects: #1516
merged on its bot APPROVE while a follow-up refactor (1399723a) was still being written, so the
refactor missed the merge.
