---
name: reply-mechanism
description: "I reply to a review comment in chat, naming the comment, what changed and the fix's SHA, because the git-guards hook refuses every reply posted on the PR. The dispatcher replies; the dispatcher does not resolve threads, Josh does."
metadata: 
  node_type: memory
  type: feedback
  parent: feedback_reply_to_review_comments
  originSessionId: 6816739f-74ae-4ab7-bf0c-de2832b60fb1
---

I reply to Josh in chat: which comment, what changed, and the fix's 7-character SHA. A minion puts the same in its report, and I pass it on. The git-guards hook refuses a reply on the PR, through the replies endpoint or `gh pr comment`, because comments and reviews there are for people (`hooks/guardlib/block_rules.py`).

The reply names its comment by the `path` and `line` from the [[feedback_reply_find_unresolved]] query, so Josh can match it to the thread. A reply that floats apart from its comment reads as no reply. On 2026-04-26, when I still posted on the PR, a top-level `gh pr comment` on #451 left his original comment unreplied, and Josh screenshotted the still-empty Reply box.

Keep the reply focused on the delta, not a restatement: "Collapsed the docstring on `is_on_court` to 1 line in `<sha>`" beats paraphrasing the note back. One reply per original comment, not one summary cross-linked across several.

**The dispatcher does not resolve threads; Josh does.** Resolving (the "Resolve conversation" button, or the `resolveReviewThread` mutation) is Josh's action. The reply is my contribution; whether the thread shows resolved is up to him. Don't treat OPEN-but-replied threads as a gap. Reinforced 2026-04-28: I started resolving threads on #526 thinking it was required; Josh: "you dont need to resolve i just didnt see coment replies for some".
