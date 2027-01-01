---
name: reply-to-review-comments
description: "Reviewer findings live in dispatcher reports, so reviewers leave no inline threads. Josh's own inline comments do, and I answer each in chat as its fix lands. The dispatcher reads reports, dispatches fixes, and fires the bot-review verdict."
metadata: 
  node_type: memory
  type: feedback
  parent: feedback_battle_review_process
  originSessionId: 6816739f-74ae-4ab7-bf0c-de2832b60fb1
---

Reviewer findings live in the dispatcher report. The dispatcher reads the reports, decides
which findings to fix, dispatches implementers, and fires the bot-review verdict. Reviewers
leave no inline threads, so for their findings the fix commit is the record and the
re-battle verdict closes the loop. Josh's own inline comments do have threads, and I answer
each in chat, as the leaves below set out.

Its leaves:

- [[feedback_reply_mechanism]]: I reply to Josh in chat, since the git-guards hook refuses a reply on the PR; Josh resolves threads.
- [[feedback_reply_find_unresolved]]: I find open threads with GraphQL `reviewThreads` filtered to `isResolved == false`.
- [[feedback_reply_as_you_go]]: I reply to each comment in chat the same turn its fix lands.
- [[feedback_reply_then_rebattle]]: push, reply in chat per comment, re-battle the new SHA, report the verdict.
