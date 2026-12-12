---
name: feedback_dismiss_approve_before_changing
description: "When I decide to change a PR that carries a bot APPROVE, I dismiss that approval before I write the change. Then I re-battle and re-fire the verdict on the new head. The ruleset's dismiss-stale-reviews-on-push clears the approval only once the push lands, which leaves the PR reading approved mid-change. FIRES WHEN I decide to change a PR whose bot review is APPROVE."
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

I find the bot's APPROVED review id, then dismiss it, each `gh` call in the background
([[feedback_background_long_commands]]):

    gh api repos/shuck-dev/volley/pulls/<n>/reviews --jq '.[] | select(.state=="APPROVED" and .user.login=="volley-reviewer[bot]") | .id'
    gh api -X PUT repos/shuck-dev/volley/pulls/<n>/reviews/<id>/dismissals -f message="Changes in progress" -f event=DISMISS

The login filter keeps the dismissal to the bot's review. Josh, 2026-12-12: "new rule, remove bot
review approve if changes are being made". Corrects: #1516 merged on its bot APPROVE while a
follow-up refactor (1399723a) was still being written, so the refactor missed the merge.
