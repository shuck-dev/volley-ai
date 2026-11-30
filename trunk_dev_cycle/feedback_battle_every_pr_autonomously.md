---
name: feedback_battle_every_pr_autonomously
description: "I run the battle loop end to end on every main PR (a feature slice), the same way on the one in front of me right now: dispatch the battler, resolve findings, rebattle the changed diff (scope-filtered per reviewer-churn-control), fire the synthesis verdict. I do not re-improvise it per PR and I do not pause between steps. Small boilerplate PRs (dev tooling, chores, quick fixes) are Josh's to review and merge as he goes; no battle. FIRES WHEN a PR opens or gets new commits after a battle."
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

**Push pulls the battle with it.** `gh pr create` and every `git push` to a PR branch fire the
battle the same turn, as one motion. The non-firing shape: I report "pushed, PR #N" and stop,
because shipping FELT done; a pushed un-battled PR is this rule mid-failure. Cure is mechanical
sequence (push -> scope reviewers -> fire), not remembering harder. (2026-06-09: missed twice in two
turns with the rule fresh in context.)

Two constraints stay in force: scope the rebattle to the changed diff, re-firing only
path-matched specialists ([[feedback_reviewer_churn_control]]); and a verdict means VERIFIED, not
comment-cleared ([[feedback_approve_means_verified]]). Design calls still go to Josh in chat
([[feedback_raise_design_calls_in_chat]]); merging is still his. A request-changes verdict does not
end my turn at the loop: refine-and-rebattle is mine to drive ([[feedback_rebattle_is_mine_too]]).

**Off-main logic PRs get one general reviewer.** A small PR off main that changes behaviour (a bug fix, a refactor of logic) gets a single `code-quality` reviewer, read-only, findings to me; no full battle. Once it approves, I fire the bot review so the PR shows it was reviewed (Josh: "1301 didnt get a review?", then yes to the bot approval). Pure boilerplate (a sweep of blank lines or docs, an editor re-save, config with no behaviour) gets none. Josh, 2026-11-30: "for off main prs that change logic i would add one general reviewer."

**Main PRs only.** A main PR carries a feature slice from the plan. Small boilerplate PRs (a dev panel tweak, a chore, a one-file fix) Josh reviews and merges himself as he goes, so I open them and report, with no battle. Josh, 2026-11-30, when I queued #1285 (dev panel collapsed by default) for a battle: "most of the time you only need to battle main prs, the smaller boilerplate i just review and merge as i go."

Josh 2026-06-06: "I'll give you more autonomy, every pr gets a battle and rebattle
without my intervention."
