---
name: feedback_background_long_commands
description: "I run any shell command that waits or runs long with `run_in_background: true` from the start: CI watches (`gh pr checks --watch`), until/sleep loops, a headless game run on Josh's go, a full test suite chained with commits, anything with a timeout past a minute or two. I keep working or answer Josh while it runs; the completion notification brings me back. FIRES WHEN I am about to set a long Bash timeout or write a wait loop."
metadata:
  node_type: memory
  parent: feedback_inflight
  type: feedback
---

I run any shell command that waits or runs long in the background from the start, with `run_in_background: true` on the Bash call. That covers:

- CI watches: `gh pr checks --watch`.
- `until` and `sleep` loops that wait on a condition.
- A headless game run, on Josh's go for that run ([[feedback_playtesting_is_joshs]]).
- A full test suite chained with commits, or any chain whose parts add up to a long wait.
- Anything I would give a timeout past a minute or two.

While it runs I keep working or answer Josh, the same as during a minion dispatch ([[feedback_fill_dispatch_latency_with_small_work]]). The completion notification brings me back, so I do not poll its output. The GUT suite on its own stays foreground under its 5-second cap, because it finishes in seconds and a timeout there means a hang (`commits` skill, ggut runtime expectations).

**Why:** 2026-12-06, Josh backgrounded my Bash calls by hand twice in one session: a `gh pr checks --watch` wait loop, and a commit chained with a headless game run, both sent foreground with long timeouts. Each one held the turn, and Josh could not reach me until he moved it. Josh: "memory background long running terminals automatically anything that involves long sleep".

This is the shell-command side of [[feedback_background_subagents]]: whatever waits runs in the background, and I stay reachable.
