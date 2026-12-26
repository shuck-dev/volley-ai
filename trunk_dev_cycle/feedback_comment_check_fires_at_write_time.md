---
name: feedback_comment_check_fires_at_write_time
description: "Check the one-line WHY-only comment rule at the moment I write a ## or # comment or move one with code, not just once at session boot from having read the code-comments skill earlier."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_checks_and_limits
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
  modified: 2026-07-27T14:47:26.107Z
---

Josh caught this 2026-07-27: I wrote a two-line `##` doc comment on
`_force_shop_unlocked()` mid-session, deep into unrelated signal-wiring work,
directly violating [[code-comments]]'s "one line, always" rule and
`CODE_STYLE.md`'s "Comments: one line, WHY only", both of which I had already
read at session boot. The rule itself was correct and present on every surface;
I just didn't re-apply it at the moment I typed the comment.

**Why:** loading a skill once at the top of a long session does not mean its
rules stay live at every subsequent Edit call. The check has to fire at the
action point (about to write a `##`/`#` line), the same way
[[feedback_only_surface_blocking_issues]] and other action-triggered rules do,
not rely on having read the text once hours of work earlier.

**How to apply:** at the moment of writing any `##` doc comment or `#` inline
comment in a `.gd` file, or moving one with code (mine, not a dispatched
minion's), before finishing the Edit: is it useful? Is this one line? Does it name a WHY, not a WHAT? If it runs past one
line, cut it to the sharpest clause or drop it. This is a self-check on my own
in-thread writes; dispatched implementers get the equivalent gate from the
code-comments skill loaded into their brief.
