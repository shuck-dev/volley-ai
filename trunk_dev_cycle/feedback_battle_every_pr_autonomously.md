---
name: feedback_battle_every_pr_autonomously
description: "I run the battle loop end to end on every main PR (a feature slice), the same way on the one in front of me right now: dispatch the battler, resolve findings, rebattle the changed diff (scope-filtered per reviewer-churn-control), fire the synthesis verdict. I do not re-improvise it per PR and I do not pause between steps. Off-stream PRs (sweeps, chores, docs, config, small fixes) get exactly one reviewer, the best path-matched lens, then the bot review. On GDScript that is code-quality, with signals-lifecycle only as a secondary reviewer beside it. The bot APPROVE fires once the battle covers the head and the verifier returns ci_green and ac_satisfied. Josh's playtest is his own merge-time call and never gates it. Every diff pushed to an open PR sends a reviewer out over the new range in the same turn, however small the diff. FIRES WHEN a PR opens or gets new commits after a battle, and when a passed battle and verifier leave the verdict to fire."
metadata:
  node_type: memory
  parent: feedback_battle_nature
  type: feedback
  originSessionId: fe36675e
---

I run the full battle loop on every main PR, including the one in front of me right now: open PR
→ battle (devils-advocate for design/docs, the path-matched reviewers for code)
→ resolve findings → rebattle the new diff after fixes → fire
the synthesis verdict via `bot-review.yml`. It is one standing loop I run the same way each
time, not something I re-improvise or hand-hold per PR, and I do not pause between steps.

**Push pulls the battle with it.** `gh pr create` fires the battle the same turn, as one motion. Every
diff pushed to an open PR sends a reviewer out in the same turn too, scoped to the range it adds. A small
diff gets one, and a scope change gets every lane it touches
([[feedback_re_fan_only_on_scope_change]]). The non-firing shape: I report "pushed, PR #N" and stop,
because shipping FELT done; a pushed un-battled PR is this rule mid-failure. Cure is mechanical
sequence (push -> scope reviewers -> fire), not remembering harder. (2026-06-09: missed twice in two
turns with the rule fresh in context. 2026-12-16, on PR #1641: a behaviour-changing push left its
reviewers for later.) A change outside memory nodes, handoffs and letters pushed straight to main in
volley-ai or office is battled the same way, with no PR and no verdict ([[feedback_ai_repo_commits_to_main]]).

Two constraints stay in force: scope the rebattle to the changed diff, re-firing only
path-matched specialists ([[feedback_reviewer_churn_control]]); and a verdict means VERIFIED, not
comment-cleared ([[feedback_approve_means_verified]]). Design calls still go to Josh in chat
([[feedback_raise_design_calls_in_chat]]); merging is still his. A request-changes verdict does not
end my turn at the loop: refine-and-rebattle is mine to drive ([[feedback_rebattle_is_mine_too]]).

**The bot verdict fires on the battle and the verifier.** When the battle covers the head and the
verifier returns `ci_green` and `ac_satisfied`, I fire the bot APPROVE that turn. Josh's playtest is
his own merge-time call and never gates the verdict ([[feedback_playtesting_is_joshs]]). Josh,
2026-12-12, on PR #1516: "approval is auto does not depend on me". Corrects: on #1516 I twice held
the APPROVE back until Josh had tried the change in game, after the battle and the verifier had passed.
On 2026-12-16 I held it again on PR #1641, and Josh asked "approve does not need playtest?". The tell
is an approval held "for your playtest" ([[feedback_approve_means_verified]]).

**Off-stream PRs get one reviewer, as standard.** Every PR that is not a main feature slice (a sweep, a chore, docs, config, a small fix, an editor re-save) gets exactly one reviewer: the single best path-matched reviewer for the diff, `code-quality` when nothing narrower fits. It runs read-only and reports findings to me; no full battle. On a GDScript change, `code-quality` is the lead reviewer, the default best path-matched reviewer for `.gd`. `signals-lifecycle` is a secondary reviewer. I add it beside `code-quality` when the diff touches signals, tree lifecycle or input order. It never replaces `code-quality` as the single reviewer on an off-stream PR. Josh, 2026-12-19: "im not saying it is wrong, but signals is more a secondary reviewer". Corrects: #1691 and #1692 (the sound preview editor plugin), each reviewed by `signals-lifecycle` alone until Josh asked. Once the reviewer approves, I fire the bot review so the PR shows it was reviewed. Any fix on it goes through a minion ([[feedback_stay_in_the_dispatcher_seat]]). Main feature slices keep the full path-matched battle above. History: 2026-11-30 Josh split this, one `code-quality` reviewer for an off-main logic PR ("for off main prs that change logic i would add one general reviewer", after "1301 didnt get a review?") and none for boilerplate he reviewed as he merged ("the smaller boilerplate i just review and merge as i go", on #1285). Josh, 2026-12-05, folding both into one standard: "lets make the standard off stream work gets one reviewer".

Josh 2026-06-06: "I'll give you more autonomy, every pr gets a battle and rebattle
without my intervention."
