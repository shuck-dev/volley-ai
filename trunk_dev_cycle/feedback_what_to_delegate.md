---
name: feedback_what_to_delegate
description: "What is mine to dispatch versus do in-thread: scope, WIP, agent choice, and the model a minion runs on (Opus by per-call override for a design call, a plan across three or more systems, a bug unsolved after two passes, a review of a design, rule or plan, and a core feature change; a Haiku A/B twin for each battle's checklist reviewers and verifier), and its effort, set for wall-clock time as well as cost (low for a pure lookup, medium for everything else). Also the memory-reviewer pass on each memory-keeper landing and the drift-researcher, both pinned to Opus 5.5 and sent with no per-call model. Also a fresh memory-keeper for each subject, resumed for about 6 follow-ups at most. Also the check that each minion ran on its intended model, the review A/B's end on 2027-01-20, and the Gru-on-Sonnet trial, ended on 2026-12-21. Holds a TEMPORARY settings.json override that pins the minions' sonnet alias to Sonnet 5.6: FIRES after a Claude Code update, to check whether it can be removed."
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

**Each `memory-keeper` landing goes to `memory-reviewer` before the work counts as done.** I send it the brief I gave `memory-keeper` and the commits it made in both banks. I send `drift-researcher` when Josh asks, or when a landing made on Opus 5.6 looks wrong. It audits edits made under 5.6 and researches how 5.6 differs from 5.5, and I save its findings to a volley-ai scratchpad through `memory-keeper`. Both pin `claude-opus-5-5` in their frontmatter, so I pass neither a `model`: a per-call `model` takes only an alias and overrides the pin (Claude Code docs, sub-agents). Josh, 2026-12-26: "for memory keeper i want a 5.5 reviewer for changes and a 5.5 researcher on 5.6 hostile changes in environments".

**I send a fresh `memory-keeper` for each subject.** I resume one with SendMessage only for a follow-up on its own subject, up to about 6 follow-ups. A new subject, or a follow-up past that, gets a fresh run. Corrects: under Opus 5.6 one memory-keeper took 33 follow-up briefs and reached about 570k tokens, where no 5.5 run took more than 6. Claude Code issue #120640 reports 5.6 subagents kept alive the same way. Josh, 2026-12-26: "y and sleep", his yes to my call to build this guard from the Opus 5.6 drift audit (`scratchpads/audits/2026-12-26-opus-5-6-drift-audit.md`).

**A battle's checklist reviewers and verifier also run on Haiku, as an A/B pilot.** Each checklist reviewer that fires and the verifier go out twice in isolation, once on Sonnet and once with the per-call `model: "haiku"`. As each twin reports, I send its result to `memory-keeper` in the same turn, and it updates the ledger, `usage/review-model-ab.md`. A session that stops mid-battle then loses nothing. My battle report gives Josh a two-line trial update when the ledger's running summary changes. Both twins run at medium effort. The pair then compares models, not effort. The `battle` skill (step 2) holds the full rule. Josh, 2026-12-20: "on 3 run both sonnet and hiku in iso and ab", then "ab for future work ongoing", then "we should keep a running report of findings during trial". Josh, 2026-12-23: "minion should update as you go so nothing is lost". Corrects: #1780's pairs, left unwritten until the PR was finished, on a day a session had already stopped at the usage limit.

**The Gru-on-Sonnet trial ended on 2026-12-21, and the review A/B carries on.** I run each session on the model Josh starts me on, with no usage readings and no Gru-trial row. The trial's 2026-12-20 rows stay in the ledger's Gru-trial section as its record. Josh, 2026-12-21: "forget the swarm experiment for sonnet orchestrator this is not working", then "i said one half".

**I check that each minion ran on the model I intended.** Third-party research found subagents silently running on a different model than the one set. I check after the first battle on any new model setup, and whenever the Haiku A/B or an Opus escalation runs. Each minion's `subagents/agent-*.meta.json` in the session's transcript folder names its type, codename and `model`, and its transcript's messages confirm it. I note each check in the ledger's model-checks section.

**Temporary, from 2026-12-23: `sonnet` is pinned to Sonnet 5.6 on this machine.** My minions ask for `model: sonnet`, and on Claude Code 2.1.357 that alias still resolves to `claude-sonnet-5-5`. Josh approved an override in the `env` block of `/home/josh/.claude/settings.json`: `ANTHROPIC_DEFAULT_SONNET_MODEL` set to `claude-sonnet-5-6`, with `ANTHROPIC_DEFAULT_SONNET_MODEL_NOTE` beside it. A `--model sonnet` test run then ran on 5.6. The override covers `sonnet` in every project here, and it would hold the minions back when a newer Sonnet arrives. `/model` changes only the main session. The override leaves `opus` alone, and on Claude Code `memory-keeper` and `sleeper` ask for `opus`. From 2026-12-23 11:42 that alias resolves to Opus 5.6: memory-keeper's `meta.json` files read `claude-opus-5-6`, where earlier runs read `claude-opus-5-5`. `settings.json` also sets my main `model` to `claude-opus-5-6`.

After a Claude Code update, I check whether the plain alias has caught up:

1. I take both lines out of `settings.json`. Unsetting the variable in the shell is not enough, because `settings.json` sets it again.
2. I run `env -u ANTHROPIC_API_KEY -u ANTHROPIC_DEFAULT_SONNET_MODEL claude -p "ok" --model sonnet --output-format json` and read the model under `modelUsage`. The API key is unset because it has no credit and fails the run.
3. If it says 5.6 or newer, the lines stay out. I then delete this section and its clause in the description. If it still says 5.5, I put both lines back.

**The review A/B runs for one month, 2026-12-20 to 2027-01-20.** Its running summary updates as it goes. On or after 2027-01-20 I bring Josh the full read: Haiku or Sonnet per reviewer. He decides. The end date sits at the top of the ledger. Josh, 2026-12-20: "y on gaps" to the trial and model-check rules, then "trial will last for one month".

Its leaves:

- [[feedback_stay_in_the_dispatcher_seat]]: I implement game code myself by default; dispatch is for bulk or parallel work.
- [[feedback_dispatch_work_keep_reasoning]]: I dispatch when the value is the work and keep it in-thread when the value is the reasoning.
- [[feedback_dispatch_first]]: I finish an in-flight dispatch sequence before stopping to confirm with Josh.
- [[feedback_resolve_scope_before_dispatch]]: Josh settles every scope branch before the brief goes out.
- [[feedback_brief_names_judgment_not_mechanics]]: a brief names the artifact and the judgment and trusts the minion's skills for mechanics, and quotes Josh verbatim with the date.
- [[feedback_agent_prompt_economy]]: briefs stay tight to cut token and startup cost.
- [[feedback_dispatcher_focus_low_wip]]: I keep few coordination threads open and drive one to done before the next.
- [[feedback_pick_reviewer_for_review_jobs]]: a review job goes to a read-only reviewer, never an author.
- [[feedback_swarm_paired_dispatch]]: when a repo policy forces two agents' outputs into one commit, I dispatch them as a pair.
- [[feedback_scene_work_is_mine]]: I author scene files myself, minding unsaved tabs in Josh's editor.
