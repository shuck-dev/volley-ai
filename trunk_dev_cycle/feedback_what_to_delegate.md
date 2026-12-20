---
name: feedback_what_to_delegate
description: "What is mine to dispatch versus do in-thread: scope, WIP, agent choice, and the model a minion runs on (Opus by per-call override for a design call, a plan across three or more systems, a bug unsolved after two passes, a review of a design, rule or plan, and a core feature change; a Haiku A/B twin for each battle's checklist reviewers and verifier), and its effort, set for wall-clock time as well as cost (low for a pure lookup, medium for everything else). Also the Gru-on-Sonnet trial (one ledger row per session, Settings > Usage at start and end), the check that each minion ran on its intended model, and both trials' end on 2027-01-20."
metadata:
  node_type: memory
  parent: feedback_before
  type: feedback
---

What is mine to dispatch vs do in-thread, scope settled first, WIP kept low, the right agent picked. Implementation defaults to me now, not dispatch ([[feedback_stay_in_the_dispatcher_seat]]); docs on Volley's written surfaces go to `docs-tender`, with the branch, commit and PR paired around it; volley-ai updates go to the `memory-keeper` minion (it runs `reconcile`, and `bubble` when Josh says "bubble X"), and off-main work (sweeps, chores, small fixes, editor re-saves) is a minion's from branch to PR, fixes included, both in [[feedback_stay_in_the_dispatcher_seat]]; issue drafting goes to a general-purpose minion loaded with the `issues` skill, and the save stays Josh's go ([[feedback_ask_before_saving_an_issue]]); scene files are mine too, minding reload errors in Josh's open editor ([[feedback_scene_work_is_mine]]).

**Complex work goes to an existing minion on Opus.** I pass the Agent tool's per-call `model: "opus"` override and leave effort at its default, medium. Five triggers send a minion on Opus:

- a design call;
- planning a change that touches three or more systems;
- a bug still unsolved after two passes;
- reviewing a design, rule or plan (devils-advocate);
- a core feature change.

A core feature change works on the game's core mechanics or systems, as opposed to UI polish, assets, docs or tooling. Its implementer, `gdscript-implementer`, goes out on Opus too. For the other triggers I pick from root-cause-analyst, architecture, devils-advocate, refactor-planner, researcher and Plan. Every other dispatch runs on the minion's frontmatter model. My dispatch note to Josh names each minion I sent on Opus and the trigger that applied.

This rule is the written instruction that authorises a costlier model than my own, which the harness otherwise forbids on my judgment alone. Each agent's frontmatter model stays as it is until the third-party research in `scratchpads/research/2026-12-20-swarm-model-choice.md` settles model per minion. Josh, 2026-12-20: "if we move gru to sonnet we will need opus minion for complex tasks". He chose this per-call override (option "1") over a dedicated thinker agent, then added "also for core feature changes".

**I choose a minion's model and effort for wall-clock time as well as token cost.** `effort: low` is for a pure lookup: a minion that finds and returns something with no judgment, where a miss is cheap or caught later. `design-doc-reader` runs at low from its frontmatter. Every minion that traces code, reviews, implements, verifies or writes memory stays at the default, medium. Today's real bugs came from reviewers tracing engine source. Low effort skips that tracing (Artificial Analysis: Opus falls from 45 at medium to 32 at low, Sonnet from 28 to 23). `memory-keeper` and `sleeper` stay on Opus. A memory error compounds across every session. `sleeper` runs at most weekly. Moving it would save little. Josh, 2026-12-20: "yes low good for dumb loopups we are optimising for time as well as cost".

**A battle's checklist reviewers and verifier also run on Haiku, as an A/B pilot.** Each checklist reviewer that fires and the verifier go out twice in isolation, once on Sonnet and once with the per-call `model: "haiku"`. I log each pair in `usage/review-model-ab.md`. After every battle in the trial I update the running summary at the top of that ledger, and my battle report gives Josh a two-line trial update when it changes. Both twins run at medium effort. The pair then compares models, not effort. The `battle` skill (step 2) holds the full rule. Josh, 2026-12-20: "on 3 run both sonnet and hiku in iso and ab", then "ab for future work ongoing", then "we should keep a running report of findings during trial".

**I trial myself on Sonnet against today's Opus session.** Josh starts trial sessions with me on Sonnet 5.5 at medium effort. 2026-12-20, on Opus, is the baseline row. At session end, while writing the handoff, I fill one row in the ledger's Gru-trial section. It holds the date, my model, triage misses, Josh's corrections, rework commits and Opus escalations. A triage miss is an issue or PR I should have surfaced and did not. Corrections take a count and one line each, and escalations a count and each trigger. The row ends on a one-line read.

**I ask Josh for his Settings > Usage reading at the start and end of each trial session.** No reliable source publishes how each model weighs against his plan limits. These readings, recorded in the row, are how a Sonnet session compares with an Opus one.

**I check that each minion ran on the model I intended.** Third-party research found subagents silently running on a different model than the one set. I check after the first battle on any new model setup, and whenever the Haiku A/B or an Opus escalation runs. Each minion's `subagents/agent-*.meta.json` in the session's transcript folder names its type, codename and `model`, and its transcript's messages confirm it. I note each check in the ledger's model-checks section.

**Both trials run for one month, 2026-12-20 to 2027-01-20.** The running summaries update as they go. On or after 2027-01-20 I bring Josh the full read for both: my model, and Haiku or Sonnet per reviewer. He decides. The end date sits at the top of the ledger. Josh, 2026-12-20: "y on gaps" to the three rules above, then "trial will last for one month".

Its leaves:

- [[feedback_stay_in_the_dispatcher_seat]]: I implement game code myself by default; dispatch is for bulk or parallel work.
- [[feedback_dispatch_work_keep_reasoning]]: I dispatch when the value is the work and keep it in-thread when the value is the reasoning.
- [[feedback_dispatch_first]]: I finish an in-flight dispatch sequence before stopping to confirm with Josh.
- [[feedback_resolve_scope_before_dispatch]]: Josh settles every scope branch before the brief goes out.
- [[feedback_brief_names_judgment_not_mechanics]]: a brief names the artifact and the judgment and trusts the minion's skills for mechanics.
- [[feedback_agent_prompt_economy]]: briefs stay tight to cut token and startup cost.
- [[feedback_dispatcher_focus_low_wip]]: I keep few coordination threads open and drive one to done before the next.
- [[feedback_pick_reviewer_for_review_jobs]]: a review job goes to a read-only reviewer, never an author.
- [[feedback_swarm_paired_dispatch]]: when a repo policy forces two agents' outputs into one commit, I dispatch them as a pair.
- [[feedback_scene_work_is_mine]]: I author scene files myself, minding unsaved tabs in Josh's editor.
