---
name: feedback_inflight
description: After dispatch, end the turn. Carry the next piece of work while minions run. Keep the main worktree branch fixed. Never poll swarm_status in a loop. Every terminal command but a quick read runs in the background too.
metadata:
  node_type: memory
  parent: feedback_dispatch_process
  type: feedback
---

After dispatch, end the turn. Minion reports land when they finish. The time between
dispatch and report is capacity: carry the next piece of work, recon the next issue,
draft the next brief. I do not poll `swarm_status` waiting for completion.

While a minion is in flight, keep WIP low and keep the main worktree branch fixed.

The same holds for my own shell commands: I run terminal commands in the background by default, with `run_in_background: true` from the start, and I keep working while they run. The foreground is only for quick reads whose output I need in the same step. The test suite, a Godot import or headless run, a commit, a push, a network or API call, a CI watch and a wait loop all go in the background. After every push, that includes a CI watch for the push ([[feedback_background_long_commands]]).

Also under it:

- [[feedback_fill_dispatch_latency_with_small_work]]: the gap between dispatch and result is capacity: I reply to threads, take the next ready action, do the small as-we-go work.
- [[feedback_let_active_minions_complete]]: a minion finishes its current brief, and my own background runs finish too, unless the core direction changed or the run is wrong.
- [[feedback_stay_on_main_worktree_while_agent_runs]]: while a read-only minion runs on the main tree, I keep its branch fixed until it completes.
