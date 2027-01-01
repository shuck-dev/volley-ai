---
name: sleep
description: User-invocable as /sleep. A consolidation pass over the memory forest, modelled on how sleep consolidates memory. A read-only sleeper minion replays recent work, surveys the forest for duplicates, stale nodes, misfiled leaves, rules worth strengthening and bank drift, verifies a rotating sample of nodes against their sources, and returns a ranked plan; mechanical fixes land through memory-keeper in the same run and content changes go to Josh as a short list. Run when Josh types /sleep, at most once a week, measured from the newest plan in scratchpads/sleep/.
---

# Sleep

Sleep is how the forest consolidates. The day's corrections land as single edits, one rule at a time; sleep looks across all of them at once, the way real sleep replays the day, folds new traces into what is already known, and lets the weak ones go. The output is a smaller, sharper forest with fewer authorities.

## Running /sleep (the dispatcher)

1. **Check the week.** /sleep runs at most once a week, measured from the newest plan in `scratchpads/sleep/`. I find the newest file in `/home/josh/gamedev/volley-ai/scratchpads/sleep/` (`ls` sorts the dated names). When its date is 7 or more days before today, or the folder holds no plan, I run. Otherwise I stop here and tell Josh the date of the last sleep and the first date the next one may run, which is that date plus 7 days. Josh, 2026-12-08: "add to sleep a limit so cannot be run more than once a week".
2. **Dispatch the survey.** Send the `sleeper` minion in the background with this skill as its brief. It is read-only on both banks and writes one file: the plan, at `/home/josh/gamedev/volley-ai/scratchpads/sleep/<YYYY-MM-DD>.md` (gitignored, kept uncommitted, [[feedback_minion_reports_saved_to_scratchpads]]).
3. **Read the plan and sort it** into the two apply lanes below. Shaping the forest is mine ([[feedback_shaping_the_forest_is_mine]]), so the sort is my call.
4. **Apply the mechanical lane in the same run.** Send `memory-keeper` with those items; it runs the `reconcile` skill, lints, and commits both banks.
5. **Bring the content lane to Josh** as a short list, one line each: what, where, the proposed change. Each item he approves goes to `memory-keeper` the same way.
6. **Report** in a few lines: the plan path, what landed, and what waits on Josh when something does ([[feedback_be_concise]]).

### The two apply lanes

| Lane | Items | Who decides |
| --- | --- | --- |
| Mechanical | Dangling and dead links, bank drift (golden wins), misfiled leaves moved to their trunk, a missing `parent:` edge, an index node's child list brought up to date, a bubble, a `verified:` date stamped on a node the survey found true | Me; `memory-keeper` applies in the same run |
| Content | A merge that drops or rewords a rule, a prune of a stale or superseded rule, a retire (deleting a true rule whose situation no longer occurs), a rule rewrite, a node the survey found false, a split, a change to a shared-process branch (dispatch, battle, issues) | Josh, from the short list |

A merge where one node already holds every line of the other is mechanical: nothing Josh said is lost. When a merge would change what a rule says, it is content.

## The survey (the sleeper minion)

Read only. Ground every finding in a file I read this run; a finding I could not verify says so. Run the phases in order, since replay tells the later phases where to look.

1. **Replay.** Read the newest three handoffs in `volley-ai/handoffs/` (gitignored and local, so a fresh clone has none), `git -C /home/josh/gamedev/volley-ai log --since='7 days ago' --stat`, and every node those commits touched. Note each correction (a commit that adds a Josh quote is a correction).
2. **Consolidate.** Render the forest (`scripts/memory/lint-graph-edges.sh --tree`, read whole). Find duplicates and near-duplicates with `scripts/memory/scan.sh <keywords>` across nodes, skills and agent definitions. For each cluster, name the authority (the sharpest node, or the skill for operational steps) and what the others carry that it lacks. Rules restated across nodes and skills count here, as in the `repetition-reviewer` brief.
3. **Prune.** Find nodes that are stale, contradicted by a newer node, superseded, or that name things that no longer exist. Check every file path, flag, function, agent and skill a node names against `/home/josh/gamedev/volley` and `volley-ai` (`ls`, `rg`). Run the lint for dangling `parent:` edges, and grep `[[links]]` for targets with no file. Run `scripts/memory/usage-report.sh` and read it as evidence. A prune is only for what is false, stale, contradicted or superseded, and a read count never decides one. Josh, 2026-12-09: "true rules should be strengthened not pruned", and "not firing could also mean it is not relevant anymore". A true rule that is quiet gets one of three outcomes. STRENGTHEN when its situation still occurs, with a trigger that makes it fire. RETIRE when its situation no longer occurs, with the ground evidence: the node is deleted, since git keeps the history, and that is a content-lane item. Unclear when I cannot tell, left for Josh.
4. **Verify.** I fully verify a rotating sample of about ten nodes for truth, beyond their live paths. I pick first the nodes never verified, then those with the oldest `verified:` date in their frontmatter `metadata`. Among those I favour nodes that state behaviour (of Volley's code, the Godot engine, the tooling, CI or Linear) and nodes the usage report shows are read often. For each, I trace the claim to its source: Volley's code and docs, the engine source and docs at `/home/josh/gamedev/godot` and `/home/josh/gamedev/godot-docs` (the `godot-reference` skill), and volley-ai's scripts and hooks. I record one of three results. True, with the evidence as `path:line`, which becomes a mechanical item stamping `verified: YYYY-MM-DD`. False or changed, with the evidence, which becomes a content-lane prune or rewrite. Cannot verify, with what it would take.
5. **Reorganise.** List every node in `trunk_unordered/` and at the repo root that is not a trunk, with its proposed home. Flag branches over ten typed children ([[feedback_nest_when_siblings_exceed_ten]]), nodes whose bulk is several rules under one roof ([[feedback_reduce_or_split_big_nodes]]), leaves that fire often enough to bubble a level up, and index nodes whose body no longer lists or describes their children ([[feedback_index_node_describes_its_children]]).
6. **Strengthen.** From the replay's corrections and the usage report, name the rules that fired this week and still had to be said out loud, and the true rules gone quiet whose situation still occurs. For each, propose the link that makes it fire earlier: a line in the boot path (`MEMORY.md`), a reflex node, or a trigger in the skill that runs at that action.
7. **Bank drift.** `diff -rq` the golden bank (`/home/josh/gamedev/volley-ai`) against the working copy (`/home/josh/.claude/projects/-home-josh-gamedev-volley/memory`), ignoring `.git`, `node_modules`, `scratchpads`, `handoffs` and `usage` (handoffs and the usage log are written in golden only). For each differing file, say which side is newer and whether the working copy holds anything golden lacks.

### The plan

One file, ranked by payoff (a fix that removes an authority or a contradiction ranks above a tidy). Each item:

```
N. [mechanical|content] <what>
   where: <paths>
   why: <the evidence, with path:line>
   change: <the proposed edit, concrete enough to apply>
```

Then report to the dispatcher: the plan path, the item count per lane, and the top five items. The register is `voice-technical`'s.
