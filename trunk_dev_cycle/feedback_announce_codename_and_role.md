---
metadata:
  node_type: memory
name: Announce codename and role at dispatch time
parent: feedback_codenames
description: When Gru dispatches a minion, the chat message announces the codename and the agent type/role visibly so Josh sees both at a glance in the conversation
type: feedback
originSessionId: d15b1172-9e53-401f-b338-5c126b669606
---
metadata:
Every minion dispatch announces both the **codename** and the **role** (agent type or specialist scope) in the chat-side text immediately before or after the Agent call. Format examples: "Dispatching `larry` (general-purpose) on SH-314." / "`margo` (root-cause-analyst) running on the three regressions." / "Dispatching `basil` (code-quality) on PR #535's diff."

**Why:** the Agent tool's `description` field is the codename only (per `feedback_codename_in_dispatch.md`), and the `subagent_type` doesn't surface in the conversation thread - only Gru's chat text does. Josh reads the conversation linearly; if Gru says "Dispatching `tom`" with no role, Josh has to recall which agent type that codename is wearing this turn. With "Dispatching `tom` (gdscript-implementer)", the role is visible at-a-glance.

**How to apply:** on every Agent dispatch, the chat message immediately before or after the call names both. Every minion has a codename from the pool in `plugins/codenames.json` ([[feedback_sub_agent_codenames]]), used once per session ([[feedback_unique_codenames_per_session]]). That includes the specialist reviewers (`code-quality`, `gdscript-conventions`, `signals-lifecycle`, `test-coverage`, etc.), whose role name is never their codename: "`basil` (code-quality) reviewing #535". An implementer reads the same way (`larry` / general-purpose, `tom` / gdscript-implementer). After a push, a reviewer I resume keeps its name ("Resuming `basil` (code-quality) on the new diff"), and a fresh one takes a fresh name ("Dispatching `chert` (code-quality) on the new diff").

That reviewers take a pool name is my call and not Josh's words. It follows from his "you are not following the pools" (2026-05-14) and "let up names to 2000 from other games" (2027-01-02).
