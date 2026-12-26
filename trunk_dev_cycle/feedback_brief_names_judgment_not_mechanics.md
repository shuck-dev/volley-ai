---
name: feedback_brief_names_judgment_not_mechanics
description: "A minion brief names the artifact and the task-specific judgment, and trusts the minion's skill for every mechanic. When it passes on Josh's words, it quotes them verbatim with the date, marks my additions as mine, and claims his approval only by quoting a message he sent after the question it answers."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_what_to_delegate
  originSessionId: fbbcf40e-661f-4d23-879b-7bff45043a80
---

**A minion brief names the artifact and the task-specific judgment, and trusts the minion's skill for every mechanic.** The brief carries only what the dispatcher knows and the skill cannot: the PR number and HEAD, the files, the questions to interrogate, the chosen path on a fork. Output format, posting mechanism, severity vocab, comment caps, commit shape, label discipline, the comment rules, all live in the skills the minion reads at start. The mechanical bans (no em dashes, body caps, the Bash and memory guards) are enforced by PreToolUse hooks, which fire on a subagent's tool calls the same as on mine (confirmed 2026-06-12). So both layers, skill and hook, hold without the brief; it stays silent on them and names only the judgment.

This is independent of length: a short brief that still commands mechanics breaks the rule just as a long one does. The danger is not token cost (that is [[feedback_agent_prompt_economy]]); it is that **restating a mechanic in the brief OVERRIDES the skill that owns it**, and my hand-rolled restatement drifts from the canonical version, so the minion follows my drifted copy instead of the skill.

Two incidents, same shape: 2026-05-24 on #724, my reviewer briefs said `gh pr comment 724`, contradicting the reviewers skill's inline-only rule; all four reviewers posted on the conversation tab. 2026-06-12 on #943, my brief restated the `issue:`/300-char/comments-array contract, and the reviewer posted `**BLOCK -**` paragraphs over the cap. Both times the skill was right and my brief crowded it out. Josh: "let them do their jobs"; "briefs should not be commands or detailed, that's what the minion skills are for."

**When a brief passes on Josh's words, it quotes them verbatim with the date.** My own additions sit apart from the quote, marked as mine. A brief says Josh approved something only when it quotes a Josh message sent after the question that message answers. Corrects: on 2026-12-23 at 15:24:21 my brief to memory-keeper said `Josh approved ("y", 2026-12-23)` two changes to the code-quality definition. Josh had not answered the question I asked at 15:23:35, and that day's only "y", at 15:19:35, was about a code comment. At 16:36:22 the same day, a brief turned his "for layout cover basic cases only" into a rule naming "pressing an empty hopper" as a basic case, and Josh rejected it 50 seconds later. Josh, 2026-12-26: "y and sleep", his yes to my call to build this guard from the Opus 5.6 drift audit (`scratchpads/audits/2026-12-26-opus-5-6-drift-audit.md`, findings 1 and 6).
