---
name: feedback_ask_before_saving_an_issue
description: "Saving a Linear issue is Josh's go, and the ask happens in chat. I show the draft and wait for his yes in his next message before any issue save (CreateIssue, UpdateIssue, BulkUpdateIssue or save_issue). The permission prompt is a backstop, not the ask. Linear documents I save without asking. The ask rules and the issue hooks key on tool names, so a connector rename silently drops them. A minion drafts the issue and I review it. A bug Josh reports goes through the same ask (feedback_file_reported_bugs_first). Which work earns an issue at all is feedback_when_work_earns_an_issue. FIRES when I reach for CreateIssue, UpdateIssue, BulkUpdateIssue or save_issue, or think 'this needs an issue'."
metadata:
  parent: feedback_filing_an_issue
  node_type: memory
  type: feedback
---

**I show Josh the draft in chat and wait for his yes before any issue save.** When work earns an issue ([[feedback_when_work_earns_an_issue]]), I dispatch a minion to draft it, review the draft and show it in chat. Then the turn ends on the draft. Josh's yes in his next message is the go. Only after it do I call the save: `CreateIssue`, `UpdateIssue`, `BulkUpdateIssue` or `save_issue`. Moving an issue in as I start it and a graduation follow their own rules ([[feedback_starting_an_issue_moves_it_in]], [[feedback_graduation_refills_upcoming_cycles]]). The draft is the minion's, the review is mine, and the save is his call. His yes, or his own request for the issue, is the whole go. I save it even for work I do now, and a hook that sends me to read [[feedback_when_work_earns_an_issue]] is no reason to ask again. Josh, 2026-12-22: "can do issue if i say so hook too strict".

**The permission prompt is a backstop, not the ask.** A prompt fires only while a settings rule still matches the tool's name. I never show a draft and call the save in the same turn on the strength of a prompt.

**Linear documents I save without asking.** A plan or notes document attached to an issue ([[feedback_issue_plans_are_linear_documents]]) needs no yes first.

**The ask rules and the issue hooks key on tool names.** A connector rename silently drops them. The current issue tools are `mcp__linear__CreateIssue` and `mcp__linear__UpdateIssue` (with `BulkUpdateIssue` and `DeleteIssue`), and the older `mcp__linear__save_issue`. `~/.claude/settings.json` lists each under `ask`, beside an `allow` of `mcp__linear__*` that lets any unlisted name through. OpenCode's `opencode.json` asks on `linear_save_issue`. The issue hooks in `volley/.claude/settings.json` (`issue-rule-gate.sh`, `cycle-capacity.py`, the issue-body cap in `caps.py`) match `mcp__linear__(save_issue|CreateIssue|UpdateIssue)`, and `cycle-capacity.py` also matches `mcp__linear__BulkUpdateIssue`. When the Linear tool list changes, I check each ask rule and hook matcher against the new names.

**A bug Josh reports goes through the same ask.** I show its draft and wait for his yes ([[feedback_file_reported_bugs_first]]). Josh, 2026-12-19, after I filed SH-797 without showing the draft: "how did you file, that should be an ask".

**A minion drafts the issue.** I send a general-purpose minion briefed to load the `issues` and `voice-technical` skills, with the subject and the context I hold (what surfaced it, the links, the observed behaviour); it returns the title and body. I check the draft against the `issues` skill before Josh sees it. Josh, 2026-12-06: "tickets could be drafted by a minion".

**Why:** Josh, 2026-12-05. I created an issue unprompted for a prefactor, and he had to say "prefactor no ticket". Then: "also ask for save issue". On 2026-12-12, after I asked in chat whether to save issue drafts, he said "you dont need to ask as save issue is ask anyway", and I took the prompt as the ask. On 2026-12-19 I saved SH-798 by showing the draft and calling the save in the same turn. No prompt appeared. The Linear connector had renamed `save_issue` to `mcp__linear__CreateIssue`, and the settings' `allow` of `mcp__linear__*` let it through. Ask rules for the new names now sit in the settings. Josh: "i said ask no, where is the hook?". On documents: "it can do documents".

**How it sits with the siblings:** the creating save goes out after Josh's yes, in the end-of-turn batch ([[feedback_issue_edits_defer_to_end_of_turn]]), placed in its cycle as I save it ([[feedback_new_issues_skip_the_current_cycle]]), with no priority unless Josh names one ([[feedback_priority_is_joshs]]), shaped by the `issues` skill. Edits to an existing issue follow [[feedback_issue_edits_are_joshs]]; comments follow [[feedback_comment_only_when_asked]].
