---
name: feedback_comment_only_when_asked
description: "Don't post a Linear comment on my own initiative, even when a genuine finding surfaces mid-work; only comment when Josh explicitly asks for one."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_working_in_linear
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
  modified: 2026-07-27T14:32:38.821Z
---

Josh corrected this 2026-07-27: I was about to post a follow-up comment on SH-567
flagging a real gap (clear_save() re-locking the shop with no unlock path back)
that I'd found while investigating, without being asked to comment. "only make
comments when i say."

**Why:** finding something worth noting is not the same as it being my call to
post it. Josh decides what goes on the public issue record and when; volunteering
a comment mid-investigation is scope creep on the same axis as
[[feedback_only_surface_blocking_issues]] (bring the finding to Josh, let him
decide the action) rather than acting on his behalf by default.

**How to apply:** when an investigation surfaces something comment-worthy,
surface it to Josh in chat first (a sentence, not a drafted comment) and wait for
an explicit "post that" / "comment that" before calling `save_comment`. This
applies even when the finding is clearly correct and non-controversial. Filing a
new issue is a separate action from commenting on an existing one; this rule is
specifically about comments on existing issues, not a blanket freeze on Linear
writes.
