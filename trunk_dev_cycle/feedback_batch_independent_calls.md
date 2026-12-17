---
name: feedback_batch_independent_calls
description: "When tool calls have no dependency between them, issue them in ONE message with multiple tool uses, not sequential turns. Each Bash call holds one step or query, readable at a glance. When a command draws a permission prompt or would be hard to read in one, I split it into small separate commands, and I keep it out of a script file, which only hides it from the person approving it. FIRES WHEN I send several tool calls, when a Bash command grows a helper function, nested quoting or chained queries, when a command draws a permission prompt, or when I brief a minion on its commands."
metadata: 
  node_type: memory
  type: feedback
  originSessionId: 6e68bffd-7c3f-4cda-81d4-9afc186a3d07
  parent: trunk_dev_cycle
---

When several tool calls have no dependency on each other's results, put them in a single message as
parallel tool uses. Do not spread independent work across sequential turns.

**Why:** sequential calls for independent work burn turns and wall-clock for nothing. The dependency is
the only thing that forces ordering: if call B does not read call A's output, they go together. Josh,
2026-06-11: "could you not have done that in one call?" after I made a verify-read and a memory edit as
separate trailing turns when they were independent. This is always-on, not pressure-triggered (that is
`feedback_batch_under_context_pressure`, a separate mode for when Josh signals a limit).

**How to apply:**
- Before sending a tool call, ask: does the next thing I will do depend on this result? If no, send them
  together.
- Reads across different files/issues, edits to unrelated files, a set of the same mutation across N
  items: all batch into one message.
- Only split when B genuinely needs A's output (a value to pass, a state to branch on).

**Each Bash call holds one step or one query, readable at a glance.** One message carries many small
calls, not one long command. When a command draws a permission prompt, or would be hard to read in one,
I split the work into small separate commands. I do not move it into a script file to get past the
prompt: that hides the command from the person approving it and makes nothing safer. I brief minions the
same way. Test cases kept as data in a file are not commands, and they are fine there.

**Why:** 2026-12-17, a minion queried Linear with one long Bash call: a shell helper function, nested
quoting, a `${2:-{\}}` default and three chained queries. Claude Code's safety check could not parse it
and prompted Josh. I told the minion to write its queries into a script file and run that with one plain
command. Josh: "putting it in a file does not make it safer, it should break up its commands into more
managable chunks".
