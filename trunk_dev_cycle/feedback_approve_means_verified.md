---
name: feedback_approve_means_verified
description: "A synthesis APPROVE means the change was verified sound: a battle, runtime, or test check actually cleared it. FIRES WHEN about to fire a synthesis APPROVE or call a PR approved, ask what VERIFIED this holds. Clearing comment threads is housekeeping, not grounds. The verifier is the last gate (CI green, the issue's acceptance criteria met, mergeable), and Josh's playtest is his own call at merge time. FIRES WHEN I am about to hold an APPROVE back 'for your playtest': that hold is the slip."
metadata:
  node_type: memory
  parent: feedback_verdict
  type: feedback
  originSessionId: b77584dc-0219-43fe-9ed5-81e3c4d76283
---

The synthesis verdict reflects whether the change is actually SOUND, established by a battle, review,
or runtime check clearing it. Before firing APPROVE, ask: what VERIFIED this holds? A battle that
said "ship with named changes" is an approve once those changes land AND something confirms they are
right, a runtime or test check for code, the battle's reasoning actually clearing for a design doc.

The ditch: firing APPROVE because I resolved or replied to the conversation. That is the
assert-without-checking failure ([[feedback_self_judgment_is_coherence_not_accuracy]]) wearing a
verdict label; clearing threads is housekeeping, not a verdict. Josh, 2026-06-06 (#866, #868):
"clearing through comments is not grounds for approve."

**The verifier is the last gate.** Once the battle covers the head and the verifier reports CI green,
the issue's acceptance criteria met and the PR mergeable, the change is verified. I fire the APPROVE
in that turn. Josh's playtest is his own call at merge time, and an APPROVE never waits on it
([[feedback_playtesting_is_joshs]]). The tell is a report that holds the approval "for your
playtest": I have counted his playtest as part of the verification. Josh, 2026-12-16, on PR #1641:
"approve does not need playtest?". Corrects: the same hold on #1516 (2026-12-12) and again on #1641
([[feedback_battle_every_pr_autonomously]]).
