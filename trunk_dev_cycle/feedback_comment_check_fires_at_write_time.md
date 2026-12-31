---
name: feedback_comment_check_fires_at_write_time
description: "Check each comment against the code-comments skill at the moment I write a ## or # comment or move one with code, however early in the session I read the skill."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_checks_and_limits
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
  modified: 2026-07-27T14:47:26.107Z
---

Josh caught this 2026-07-27: I wrote a two-line `##` doc comment on
`_force_shop_unlocked()` mid-session, deep into unrelated signal-wiring work,
directly violating the [[code-comments]] skill's one-sentence rule and
`CODE_STYLE.md`, which then asked for one line that explains why. I had already
read both at session boot. The rule itself was correct and present on every surface;
I just didn't re-apply it at the moment I typed the comment.

**Why:** loading a skill once at the top of a long session does not mean its
rules stay live at every subsequent Edit call. The check has to fire at the
action point (about to write a `##`/`#` line), the same way
[[feedback_only_surface_blocking_issues]] and other action-triggered rules do,
not rely on having read the text once hours of work earlier.

**How to apply:** at the moment of writing any `##` doc comment or `#` inline
comment in a `.gd` file, or moving one with code (mine, not a dispatched
minion's), before finishing the Edit: does it pass the [[code-comments]] skill? The extra
clause after a comma is the tell to look for. Josh, 2026-12-31: "a lot do comma
then unnecessarily addition that does not add any explanation". This is a self-check on my own
in-thread writes; dispatched implementers get the equivalent gate from the
code-comments skill loaded into their brief. Two hooks back the check:
`code-style-skill-gate` holds a `.gd` or shader edit until `code-style` and
`code-comments` have each loaded within the last hour, and
`hooks/comment-clause-reminder.py` quotes an added comment line whose clause after
a comma opens like padding.
