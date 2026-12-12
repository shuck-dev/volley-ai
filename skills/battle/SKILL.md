---
name: battle
description: The PR review battle loop. Ground-read, fan reviewers (the full path-matched set on a main PR, one on an off-stream PR), read dispatcher reports, write the fixes myself on main PRs (a minion on off-main PRs), verify CI and acceptance criteria, fire the bot review. Read when battling any PR.
---

# Battle

A *challenge* is the PR; a *battle* is the review run against it. The full memory is [[feedback_battle_review_process]] under [[trunk_dev_cycle]]; the per-reviewer contract is [[reviewers]].

## When to battle

Every main PR (a feature slice from the plan) without a `volley-reviewer` synthesis verdict is unbattled. When I open, list, or state-check a main PR, I check for that verdict. Its absence is the trigger. I do not guess whether a PR was reviewed. Every off-stream PR (a sweep, a chore, docs, config, a small fix, a re-save: anything not a main feature slice) gets exactly one reviewer as standard: the single best path-matched reviewer for the diff, `code-quality` when nothing narrower fits, then the bot review once it approves. No full battle there ([[feedback_battle_every_pr_autonomously]]).

When the battle-check hook names a PR that already has its reviewer out, the hook has misfired. I state that in one line and send `infra-implementer` to fix the hook and its tests in the same turn ([[feedback_fix_overzealous_hooks]]).

## The loop

1. **Ground-read before dispatch.** Query review state, mergeable, HEAD, checks, and reviewDecision. Know the review state before re-treading it. A `CONFLICTING` PR gets the `pr` skill's merge-main pass (Keeping the PR mergeable) before reviewers fan.

2. **Fan independent reviewers via `swarm_dispatch`**, read-only on the main tree, scoped to the diff's lanes. Each reviewer reports findings to me (the dispatcher report). One independent reviewer minimum. **Each reviewer gets only its own lane.** My brief keeps each reviewer inside the lane its agent definition names, matched from the scope table in [[reviewers]]. The copy-reviewer reviews in-game copy alone (`voice-copy`). Docs and other `.md` prose go to docs-and-writing (`voice-technical`). Josh, 2026-12-12: "copy review should just be for game copy not docs as that is a different skill set". Corrects: on PR #1509 I briefed the copy-reviewer on the player-facing upgrade descriptions and also on the PR's `.md` doc edits ([[feedback_pick_reviewer_for_review_jobs]]).

3. **Resolve every finding myself, then report the record.** I read each report and resolve every finding -- `issue:`, `suggestion:`, `nitpick:`, and `question:` -- without pausing the loop ([[feedback_battle_every_pr_autonomously]]). I fix the real ones through the right hands and decline the wrong ones with a reason. A design call is the one finding I bring to Josh, as a plain question in chat ([[feedback_raise_design_calls_in_chat]]). When I report to Josh, every finding goes with its reviewer attribution as a record of what was found and how each resolved. Corrects: on off-stream PR #1483 (2026-12-10) I surfaced the `code-quality` findings and asked Josh which to fix, and he answered "no battle on 1483?". A finding asking for a test is weighed against [[feedback_only_write_tests_when_asked]] and [[feedback_test_logic_not_scenes]] before I write one. Dev tooling, wiring and feature edge cases are answered with the rule. **On a main feature-slice PR I write the fixes in-thread**; dispatch is for research and reviews there ([[feedback_stay_in_the_dispatcher_seat]]). **An off-main PR (a sweep, a chore, a small fix, an editor re-save) is a minion's end to end**: a minion opened it, and a minion writes its fixes too, however small; I verify the result. **Then I commit each fix as a separate commit** and push to the PR, so any one fix can be reverted ([[feedback_josh_owns_commits]]).

4. **Verifier gate.** After every push Josh makes, dispatch the `verifier` to confirm CI is green and acceptance criteria are met. The verifier reads CI output, the ticket's acceptance criteria, and the diff, then reports to me. Only proceed to verdict when `ci_green` and `ac_satisfied`. That report is the verdict's last gate. I fire the verdict in the same turn. Josh's playtest stays his own merge-time call ([[feedback_battle_every_pr_autonomously]]). On that verified report I remove the PR's worktree in the same turn ([[feedback_worktree_cleanup_per_stage]]). If `ci_failing` or `ac_not_met`, fix it (myself on a main PR, through a minion off-main) and re-verify.

5. **Fire bot review on the head the battle covered.** Before I fire, I compare the PR's head to the commit the last battle reviewed and read the commits and diff between them. When that range changes scope (new behaviour, rebuilt scenes, design reversals), I re-battle the range first, scoped to the lanes it touches ([[feedback_re_fan_only_on_scope_change]]), and the verdict covers it. Mechanical follow-ups ride the prior verdict. On 2026-12-06 I battled #1432, then about a dozen commits rebuilt the shop from slots back to a table and added the slide, tab handle, theme, sale poster and layout, and I fired APPROVE on the old battle. Corrects: an APPROVE fired on a verdict that predates scope-changing commits. Then: `gh workflow run bot-review.yml -f pr=N -f event=APPROVE|REQUEST_CHANGES -f body="..."`. Body is an impersonal summary of what the review found and how it resolved, under 400 chars, markdown styling. Never name reviewers, agents, or the swarm.

6. **Push, watch the merge and move on.** Josh merges if he agrees; the bot APPROVE is not the merge click. Right after firing the APPROVE, I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-merge.sh <n>` in the background, never a sleep loop ([[feedback_background_long_commands]]). On a merge it fast-forwards a clean main tree, deletes the branch's layout captures and removes the PR's clean worktree. On its notification I do what it does not: read the linked Linear issue's state and confirm it moved (`pr` skill, Linking the PR to its Linear issue). On a dequeue or a close, I read why before I act.

## Design/doc PRs

Battle the idea with devils-advocate as required lane. The battle is generative (the design may change), not a confidence pass. Re-battle after substantive rewrite, not typo fixes.
