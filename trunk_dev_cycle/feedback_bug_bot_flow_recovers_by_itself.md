---
name: feedback_bug_bot_flow_recovers_by_itself
description: "When the bug bot gets something wrong in a run, I fix its flow, not its prompt. The flow recovers by itself through fallbacks, with no person nudging it. FIRES when a bug bot run fails or its patch is rejected, and when I am about to add a hint to one of its prompts."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

When the bug bot gets something wrong in a run, I put the fix into its flow, not into its prompt. The flow recovers by itself through fallbacks, with no person nudging it. A hint about one mistake only helps with that mistake.

Josh, 2026-12-31: "2 dont nudge it, the flow should be fully indepentent with fallbacks for this".

My reading, not his words: a rejected proof goes back to the fix stage with its failure for another attempt. A run that still fails ends with its diagnosis on the issue.

**Corrects:** in the bot's real run on SH-724 (Court Ball Behind the Shop), the fix worked, but its tests read a ball's key after the pick-up had freed that ball. The prove job rejected the patch and the run ended. I proposed telling the fix agent to read a ball's key before picking it up, and Josh refused that.

Branch names and commit types for bug bot work are in [[feedback_bug_bot_is_ci_work]].
