---
name: feedback_background_subagents
parent: feedback_sending
description: "Every agent dispatch is background, in both harnesses and without exception. In the OpenCode harness the `subagent` tool defaults to FOREGROUND, so pass `background: true`; `swarm_dispatch` is non-blocking already and is the path for a fan-out. In Claude Code a `web-fetch` agent call defaults to the foreground, so I pass `run_in_background: true` and keep working until its report arrives. Never leave a dispatch interactive: the report arrives as a notification either way, and blocking burns the gap that is capacity for the next piece of work."
node_type: memory
type: feedback
originSessionId: 95c429e0-5fd5-4072-8290-b32b1739e79e
modified: 2026-12-04T23:22:25.000Z
---

**Always dispatch agents in the background.** A background dispatch keeps the
dispatcher reachable: the report arrives as a notification either way, so
blocking on the minion buys nothing and burns the gap that is capacity for the
next piece of work ([[feedback_fill_dispatch_latency_with_small_work]]).

This holds for parallel research, independent audits, long investigations, and
every implementer or reviewer dispatch. Don't serialise out of habit. My own
long shell commands go to the background the same way
([[feedback_background_long_commands]]).

**How to apply, by harness:**
- **OpenCode, a fan-out:** use `swarm_dispatch`. It is non-blocking by design and
  is the preferred path; it fans out N minions and returns at once
  ([[feedback_swarm_dispatch_tools]]).
- **OpenCode, a single `subagent` call:** the tool defaults to FOREGROUND here,
  so pass `background: true` explicitly. Relying on the default is what blocks
  the turn; there is no case in this project that wants that.
- **Claude Code, the `Agent` tool:** it defaults to background; never pass
  `run_in_background: false`.
- **Claude Code, a `web-fetch` agent:** I pass `run_in_background: true` on
  every `web-fetch` call, like every other subagent. The tool description runs
  `web-fetch` in the foreground by default, and this rule overrides that
  default. While it reads the page, I keep working, for example building what
  the page is needed for, and I act on its report when it arrives.
- The report is a notification in every case; do not wait, poll, or narrate a
  holding state ([[feedback_fill_dispatch_latency_with_small_work]]).
- Brief each agent fully (goal, context, constraints, output shape); they start
  cold ([[feedback_agent_prompt_economy]]).
- When several agents must collaborate, give them a shared markdown scratchpad;
  tell each the path, which section it owns, and to read the others before
  finalising.
- Verify claimed work by reading the artifacts, not the summary
  ([[feedback_verify_state_by_reading_ground_truth]]).

After dispatch, end the turn ([[feedback_dispatch_first]]) and stay in the
dispatcher seat ([[feedback_stay_in_the_dispatcher_seat]]).

Josh, 2026-07-26: "always backgroud agents you should know that", said after I
passed `run_in_background: false` on an implementer dispatch, with this rule
already written but orphaned at the forest root where a dispatch-time descent
never reached it.

Josh, 2026-12-04: "edit memory to cover backgrounded always", after I ran a docs
reviewer as a `subagent` at its foreground default and blocked the turn. The
stale surface: this rule described the Claude Code `Agent` tool, whose default
is background, while the OpenCode `subagent` default is foreground.

Josh, 2026-12-18: "memroy for fetch in background too", after I dispatched a
`web-fetch` agent to read a GitHub docs page and waited on it in the
foreground, following the tool description's default.
