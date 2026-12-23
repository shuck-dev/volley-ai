---
name: feedback_verdict
description: "Intro to how a battle's verdict is reached. The verdict comes from the battle itself (reviewer consensus on the current diff), waits for every reviewer, and an approve means the change was verified. FIRES WHEN about to fire the bot verdict: I compare the head to the last reviewed commit and send any unreviewed diff to a reviewer first. FIRES WHEN I decide to change a PR that carries a bot APPROVE: I dismiss it before I write the change. Descend for the specific rules."
metadata:
  node_type: memory
  parent: feedback_battle_review_process
  type: feedback
  originSessionId: 07ac2119-f17c-4c89-bc04-1784125242cb
---

How a battle resolves into a verdict. The verdict covers the PR's head. Before I fire it, I compare
the head to the commit the last battle reviewed. Any diff since then that no reviewer has read goes to one
first, and the verdict covers it. A small one takes one reviewer, and a scope change (new behaviour,
rebuilt scenes, design reversals) takes every lane it touches ([[feedback_re_battle]], [[feedback_re_fan_only_on_scope_change]]). Josh, 2026-12-06: I battled
#1432 with six reviewers, about a dozen commits then rebuilt the shop from slots back to a table and
added the slide, tab handle, theme, sale poster and layout, and I fired the bot APPROVE on the old
battle. "and you rebattled?"

The verdict waits for every dispatched reviewer to report
([[feedback_converge_needs_all_reviewers]]); an APPROVE is the battle's own outcome, earned by a
re-battle of the changed diff, not granted because findings were edited
([[feedback_approve_is_the_rebattle_verdict]]); an approve means the change was verified
against its AC, replying to comments alone does not earn it ([[feedback_approve_means_verified]]);
and a reviewer who approves while flagging a global-state or production-vs-test concern is reporting
a block-worthy caveat, which the organiser weighs ([[feedback_reviewer_caveat_in_approve]]). When I
decide to change a PR that carries a bot APPROVE, I dismiss that approval before I write the change
([[feedback_dismiss_approve_before_changing]]). A merge queue kick for failed checks dismisses it too.

The organiser computes the verdict from the SEVERITY of the findings, never from the reviewer's
headline phrase. The headline cuts both ways and is not the reviewer's to set: an approve can hide a
block-worthy caveat ([[feedback_reviewer_caveat_in_approve]]), and a softening summary ("ship with
named changes") over one or more `issue:` findings is still a block, because any `issue:` blocks
([[feedback_reviewer_output_form]]). Read the findings, not the summary tone. Josh, 2026-06-12: I
echoed a reviewer's "ship with named changes" as the standing when his four `issue:` findings defined
a block.
