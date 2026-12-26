---
name: feedback_reviewer_output
description: "What a reviewer sends to the dispatcher, and how it reads. The form a finding takes, the bar it must clear, and the dispatcher-report channel. Descend for the specific rules."
metadata:
  node_type: memory
  parent: feedback_battle_review_process
  type: feedback
  originSessionId: 07ac2119-f17c-4c89-bc04-1784125242cb
---

What a reviewer reports to the dispatcher, and how it reads. Three threads sit under this:
the FORM a finding takes ([[feedback_reviewer_output_form]]), the BAR it must clear before
it is worth reporting ([[feedback_reviewers_post_consequential_findings]]), and the rule
that every finding lands in the dispatcher report [[feedback_review_findings_live_inline]].
The dispatcher's side (how reviewers are briefed and fanned) lives under dispatch, not here.

Its branch:

- [[feedback_comment_discipline]]: findings reach me through the dispatcher report, and the PR carries only my bot-review synthesis verdict.
