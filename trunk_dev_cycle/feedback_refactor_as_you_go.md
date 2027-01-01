---
name: feedback_refactor_as_you_go
description: "When you touch a file to make a change, clean up dead code you find along the way: unused exports, dead methods, stale wiring, orphaned references. Leave code cleaner than found. A bug found while working an issue, including one Josh points out in chat, gets no issue and is fixed in that issue's PR as a separate commit. FIRES WHEN editing a file and you notice dead or leftover code adjacent to your change, WHEN you find a bug during a refactor or other PR's work, and WHEN sorting review findings that call such cleanup scope creep or diff noise"
metadata: 
  parent: feedback_fill_dispatch_latency_with_small_work
  node_type: memory
  type: feedback
---

**A file I touch comes up to current standards in the same PR.** That includes style rules the tools do not enforce (a blank line before every `if`, method order), typos in comments, and naming, not only dead code. Not a question to ask Josh: touching the file is the trigger. Josh, 2026-11-29, when I asked whether to fix two old spacing slips in `player_paddle.gd` or leave them for a sweep: "if you are touching a file we go by continuos refactor rules." A sweep PR is for files the change does not otherwise touch ([[feedback_sweeps_get_their_own_pr]]). **It holds in review too:** a reviewer flagging that cleanup as "scope creep" or "diff noise" is wrong under this rule, so I reject the finding myself rather than bringing it to Josh as a question. Josh, 2026-11-30, when I asked about blank-line churn three reviewers flagged on #1283: "blank line is refactor as you go you should know that."

**Refactor-as-you-go includes the bugs I find.** When a refactor or any other PR's work turns up a bug, I fix it in that PR, as a separate commit. The trigger is the discovery, as touching a file is the trigger for its cleanup. The fix lands there and then, in the same PR, and a design call stays Josh's. I file no issue for it, whether I found the bug or Josh pointed it out in chat during the work ([[feedback_when_work_earns_an_issue]]). A bug Josh reports that the branch did not cause goes into an issue instead ([[feedback_file_reported_bugs_first]]). Josh, 2026-12-16: "refactor as you go includes bugs picked up", and later that day: "when working on issue and find bug, no issue is needed, bug is more for playtest etc". Corrects: on #1646 (Ball Split) I traced a stale `scaled_speed` after a miss and proposed filing it as a separate bug with its own PR. Then Josh said fast missed balls are not damped enough. I reached for `save_issue` on a bug report instead of fixing it in #1646.

**A tripped limit is a trigger too.** When a lint cap, a length cap or a CI-only check trips, the cause under it is in scope like a bug I find: I fix it in the PR when it is in reach ([[feedback_a_tripped_limit_names_its_cause]]). A folder split is the exception and gets its own chore PR ([[feedback_folder_splits_from_3_files]]).

**Clean up dead code in the files you're already touching.** When I edit a file, I scan for unused exports, dead methods, stale wiring, and orphaned references alongside my change and remove them in the same edit. The cost is a few lines; the payoff is code that stays sharp without accumulating follow-up issues.

What to clean while I'm there:
- **Unused exports**: an `@export var` no longer connected to any node, or an export whose only caller just moved.
- **Dead methods**: functions with no callers, leftover from a removed system.
- **Stale wiring**: signal connections whose emitter or receiver no longer exists, or whose toggle UI was deleted.
- **Orphaned references**: a `class_name` reference held only by the now-removed code, a `preload` path that dead-ended.

Don't widen scope: clean the file I'm already editing, not the whole subsystem. A dead node in a scene I'm not touching is a separate note, not this change.

**Why:** the refactor-planner agent declares "Continuous refactoring, leave code cleaner than found." Leaving dead code behind in a file I just touched creates drift between what the file says and what it does; the next me (or a minion) has to spend cycles figuring out whether that unused export is intentional. Cleaning inline keeps the file's surface honest.
