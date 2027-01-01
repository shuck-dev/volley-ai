---
name: feedback_battle_review_process
description: "The end-to-end PR battle/review loop. Dispatch reviewers, collect their dispatcher reports, resolve a verdict, fire the bot-review, push and move on. Josh's gate is the merge."
metadata: 
  node_type: memory
  parent: trunk_dev_cycle
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

The full loop for battling and approving a PR. Sub-rules on reviewer output live in
[[feedback_reviewer_output]]; battle depth in [[feedback_battle_is_a_confidence_pass]];
the trigger that fires a battle is [[feedback_missing_synthesis_means_battle_needed]].
This file is the spine that ties them into a process. A change pushed straight to main in a
repo with no PRs runs only the fan and resolve steps, by the battle skill (When to battle).

Its branches and leaves:

- [[feedback_battle_nature]]: what a battle is, a confidence pass over a shipped challenge run end to end on every PR.
- [[feedback_missing_synthesis_means_battle_needed]]: a PR without a synthesis verdict has not been battled, so I battle it.
- [[feedback_review_needs_one_independent_reviewer]]: every PR gets at least one independent reviewer before I call it reviewed.
- [[feedback_reviewer_output]]: what a reviewer sends the dispatcher, and the bar a finding clears.
- [[feedback_synthesize_from_inline_threads]]: I resolve the verdict from the dispatcher reports once every reviewer has reported.
- [[feedback_verdict]]: how the verdict is reached, and that an approve means verified.
- [[feedback_re_battle]]: every diff pushed to an open PR gets a reviewer on the new range, and a scope change gets a wider re-battle.
- [[feedback_reply_to_review_comments]]: the fix is the reply; the re-battle verdict closes the loop.
- [[feedback_agents_commit_like_team]]: each code-writing agent commits its own work, and review happens in the challenge.
- [[feedback_approved_human_is_a_review]]: Josh's merge is a review; I keep it apart from specialist fan-out when counting coverage.

## The loop

1. **Ground-read before dispatch.** Read state, mergeable, HEAD, checks, and reviewDecision.
   Then **fan reviewers** with the fan-out tool the harness has
   ([[feedback_dispatch_tool_by_harness]]), read-only on the main tree, scoped to the
   diff's lanes. Each reviewer reports findings to me (the dispatcher report), not to the PR.
   My brief keeps each reviewer inside the lane its agent definition names: in-game copy to
   the copy-reviewer, docs and other `.md` prose to docs-and-writing
   ([[feedback_pick_reviewer_for_review_jobs]]).
   A direct "battle X" from Josh is the trigger.

2. **Resolve every finding myself, then report the outcome.** Every reviewer reports their
   findings through the dispatcher-report channel. I read each report and resolve every
   finding -- `issue:`, `suggestion:`, `nitpick:`, and `question:` -- without pausing the loop
   ([[feedback_battle_every_pr_autonomously]]). I fix the real ones and decline the wrong ones
   with a reason. A design call inside the issue the PR closes is the one finding I bring to
   Josh in chat ([[feedback_raise_design_calls_in_chat]]). A concern outside that issue stays
   out of my report ([[feedback_only_surface_blocking_issues]]). My report to Josh gives the
   outcome and any finding that changes something for him ([[feedback_be_concise]]). Who found what and
   how each resolved stays in the reviewers' reports and the fix commits. I write the fixes in-thread on a main feature-slice PR; an off-main PR (sweep, chore, small fix, editor re-save) was opened by a minion and gets them from a minion
   ([[feedback_stay_in_the_dispatcher_seat]]) and commit each one on its own, so any fix
   can be reverted ([[feedback_josh_owns_commits]]). Once every finding is resolved, I sort
   them into lessons and send them to `memory-keeper` for the minions' definitions
   ([[feedback_battle_lessons_shape_minions]]).

3. **Fix, don't re-battle wholesale.** After the fix lands, re-battle only the fixed diff
   with the blocked reviewer. A clean re-battle returns approve; I fire the verdict.

4. **Resolve the verdict against the AC.** After reviewers report clean, I check the PR
   meets its issue's AC. A bug found later that means the PR cannot meet its AC is
   unfinished work that folds into the same PR.

5. **Fire the bot review.** `gh workflow run bot-review.yml -f pr=N -f event=APPROVE|REQUEST_CHANGES -f body="..."`. The body is an impersonal summary of what the review found and how it resolved, at most 300 chars, and it never names reviewers, agents or the swarm. It ends on the resolutions, with no choice left for the maintainer. An approval body says what changed and why, for a reader with no context. A re-approval's body covers only the range since the last verdict, and gives the reason for that change. The range has one exception, which is Gru's reading: when several small pushes follow each other, it runs back to the last approval that explained itself, because a reader opens the latest one. I fire it, and run the merge watch, from the volley main tree, because the approve-cleanup hook removes the PR's worktree (the `battle` skill, step 5).

6. **Push and move on.** CI runs itself. Act only on failure. The decision is Josh's: he
   merges if he agrees. No auto-merge.

## Bot-review body shape

Short, impersonal, at most 300 chars, with the verdict on its own line. I write what changed and why,
what the review found and how each finding resolved, and who found it stays in the reviewers' reports.
Shape:

```
Autoplay used to start through a deferred call, because the court had not yet given it a paddle. That hid the start-up order. The court now starts autoplay after wiring the paddle, and the autoplay button reads that state when it is ready. The review found nothing blocking.

Verdict: **approve**.
```
