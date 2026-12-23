---
name: feedback_re_battle
description: "Intro to when a battle runs again. Every diff pushed to an open PR gets a reviewer on the new range, and a scope change brings back every reviewer whose surface it touches. A merged PR gets no review. Descend for the scoping rules."
metadata:
  node_type: memory
  parent: feedback_battle_review_process
  type: feedback
  originSessionId: 07ac2119-f17c-4c89-bc04-1784125242cb
---

When a battle runs a second time, and how wide. Every diff I push to an open PR gets a reviewer on
the new range, in the same turn as the push. A small diff gets one path-matched reviewer, mechanical
follow-ups on a converged PR included. A push that changes scope brings back every reviewer whose
surface it touches ([[feedback_re_fan_only_on_scope_change]], [[feedback_reviewer_churn_control]]).
The push made the prior synthesis verdict stale, so the new review earns a fresh one
([[feedback_re_review_after_label_strip]]). If the PR has merged, I send no review.
