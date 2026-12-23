---
name: feedback_coupled_prs_are_drafts
description: "Every PR opens draft and stays draft until the bot APPROVE lands on it; then I switch it ready with `gh pr ready`, so it can merge and the watch-merge flow can land it. Josh still merges by hand. Coupling is one reason a draft stays draft longer. A synthesis APPROVE means verified; ready follows it. A conflict that might happen holds no PR back, because the merge queue tests the combined result. FIRES WHEN I am about to hold or order PRs around a possible conflict."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_pr_shape
  originSessionId: b1489a97-03c8-47b5-a015-d6527748dc96
---

**Every challenge opens as a draft (`gh pr create --draft`) and stays draft until the bot APPROVE lands on it.** A draft cannot merge, so once the bot approval is on the PR (the `zaphod-approved` label present), I switch it ready with `gh pr ready`, in the same turn as firing the APPROVE. That lets the watch-merge flow land it. Josh still merges by hand; ready is not the merge. Authority: `.claude/skills/commits/SKILL.md` (Push and merge) and `dispatch/SKILL.md` step 5. Josh, 2026-12-20: "once a pr is zaphod-approved ... it can be switched to ready". Replaces Josh, 2026-06-09: "i flip ready."

Coupling is one reason a draft stays draft *longer*, not the trigger to draft (everything is draft anyway). A PR is coupled when a sibling's merge will force a rework of its diff; it cannot land in its current shape, so flag that and do not waste reviewer rounds on a diff that will change. (2026-05-10, Banana Tank: #600/#601 stayed ready while reviewers fanned, then rounds were wasted once the design doc #603 landed and the diff moved.)

**Possible conflicts are the queue's job.** I send each PR on when it is ready, and I do not hold one back or order PRs around a clash that might happen. The merge queue tests the combined result, and I act on a kick ([[feedback_dismiss_approve_before_changing]]). When GitHub reports a conflict that keeps a PR out of the queue, I resolve it then (`pr` skill, Keeping the PR mergeable). Josh, 2026-12-23: "dont worry about conflicts that is what the queue is for".

**How to apply:**
- The dispatcher switches the PR ready with `gh pr ready` once the bot APPROVE is on it, never before.
- Battle a draft as normal; draft state does not block review (this session battled #911/#914 as drafts).
- Every draft branches from `main`; work that builds on an open draft waits in the plan and starts from `main` once that draft has merged, as the `pr` skill sets out (Branching from main).
- No "call it ready or another round?" question, ever: the ready-flip is automatic once the bot APPROVE lands. Every new diff gets a reviewer, so the only dispatcher call left is whether it needs one or a wider re-fan ([[feedback_re_fan_only_on_scope_change]]).
