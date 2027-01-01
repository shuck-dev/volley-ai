---
name: feedback_ask_before_saving_an_issue
description: "Saving a Linear issue is Josh's go, and the ask happens in chat. I show the text before any issue save (CreateIssue, UpdateIssue, BulkUpdateIssue or save_issue). If he asked for it and I guessed none of its intent, I then save without waiting. If I had to guess, or he did not ask for it, I wait for his yes in his next message. A project's summary and description (CreateProject, UpdateProject) follow the same rule. The permission prompt is a backstop, not the ask. Linear documents I save without asking. The ask rules and the issue hooks key on tool names, so a connector rename silently drops them. A minion drafts the issue and I review it. A bug Josh reports goes through the same ask (feedback_file_reported_bugs_first). Which work earns an issue at all is feedback_when_work_earns_an_issue. FIRES when I reach for CreateIssue, UpdateIssue, BulkUpdateIssue, save_issue, CreateProject or UpdateProject, or think 'this needs an issue'."
metadata:
  parent: feedback_filing_an_issue
  node_type: memory
  type: feedback
---

**I show Josh the text in chat before any issue save.** When work earns an issue ([[feedback_when_work_earns_an_issue]]), I dispatch a minion to draft it, review the draft and show it in chat. Whether I then wait depends on who asked for it:

- **He asked for it, and I guessed none of its intent:** I show the text, then save without waiting.
- **He asked for it, and I had to guess some of its intent:** I show the text and wait for his yes (my reading, not his words).
- **He did not ask for it:** I show the text and wait for his yes.

Where I wait, the turn ends on the draft, and his yes in his next message is the go. His yes to a shown draft needs no second ask. The saves are `CreateIssue`, `UpdateIssue`, `BulkUpdateIssue` and `save_issue`. Moving an issue in as I start it, a graduation and cutting an over-cap `patch` back follow their own rules ([[feedback_starting_an_issue_moves_it_in]], [[feedback_graduation_refills_upcoming_cycles]], and the `issues` skill, Body). The draft is the minion's, the review is mine, and the save is his call. The three cases hold even for work I do now, and a hook that sends me to read [[feedback_when_work_earns_an_issue]] is no reason to ask again. Josh, 2026-12-22: "can do issue if i say so hook too strict".

**A project's summary and description follow the same rule.** I show them as text in chat before any `CreateProject` or `UpdateProject` that sets them. What they say is the `issues` skill's (A project's summary and description). Corrects: on 2027-01-01 Josh made the project Create Ball Lost Mechanic and asked me for a spike and descriptions. I called `UpdateProject` and `CreateIssue` without showing him the text, and he rejected both.

**The permission prompt is a backstop, not the ask.** A prompt fires only while a settings rule still matches the tool's name. I never show a draft and call the save in the same turn on the strength of a prompt.

**Linear documents I save without asking.** A plan or notes document attached to an issue ([[feedback_issue_plans_are_linear_documents]]) needs no yes first.

**The ask rules and the issue hooks key on tool names.** A connector rename silently drops them. The current issue tools are `mcp__linear__CreateIssue` and `mcp__linear__UpdateIssue` (with `BulkUpdateIssue` and `DeleteIssue`), and the older `mcp__linear__save_issue`. `~/.claude/settings.json` lists each under `ask`, beside an `allow` of `mcp__linear__*` that lets any unlisted name through. `UpdateIssue` is listed since 2027-01-01, so a status or cycle move prompts too, and I still do not ask in chat before one. I had asked Josh whether issue edits should always ask him first, and he answered "2 yes but usually volley ai does not get issues". In volley sessions `issue-move-gate.py` asks on any `UpdateIssue` change beyond state and cycle. OpenCode's `opencode.json` asks on `linear_save_issue`. The issue hooks in `volley/.claude/settings.json` (`issue-rule-gate.sh`, `cycle-capacity.py`, `issue-move-gate.py` and the issue-body cap in `caps.py`) all match `mcp__linear__(save_issue|CreateIssue|UpdateIssue|BulkUpdateIssue)`. Before a call, `caps.py` matches every `mcp__linear__` tool. A match only runs the hook: `issue-rule-gate.sh` acts on creates alone, and `issue-move-gate.py` on `UpdateIssue` alone. When the Linear tool list changes, I check each ask rule and hook matcher against the new names.

**A bug Josh reports goes through the same ask.** I show its draft and wait for his yes ([[feedback_file_reported_bugs_first]]). Josh, 2026-12-19, after I filed SH-797 without showing the draft: "how did you file, that should be an ask".

**A minion drafts the issue.** I send a general-purpose minion briefed to load the `issues` and `voice-technical` skills, with the subject and the context I hold (what surfaced it, the links, the observed behaviour); it returns the title and body. I check the draft against the `issues` skill before Josh sees it. Josh, 2026-12-06: "tickets could be drafted by a minion".

**Why:** Josh, 2026-12-05. I created an issue unprompted for a prefactor, and he had to say "prefactor no ticket". Then: "also ask for save issue". On 2026-12-12, after I asked in chat whether to save issue drafts, he said "you dont need to ask as save issue is ask anyway", and I took the prompt as the ask. On 2026-12-19 I saved SH-798 by showing the draft and calling the save in the same turn. No prompt appeared. The Linear connector had renamed `save_issue` to `mcp__linear__CreateIssue`, and the settings' `allow` of `mcp__linear__*` let it through. Ask rules for the new names now sit in the settings. Josh: "i said ask no, where is the hook?". On documents: "it can do documents".

**How it sits with the siblings:** the creating save goes out as the three cases above allow, in the end-of-turn batch ([[feedback_issue_edits_defer_to_end_of_turn]]), placed in its cycle as I save it ([[feedback_new_issues_skip_the_current_cycle]]), with no priority unless Josh names one ([[feedback_priority_is_joshs]]), shaped by the `issues` skill. Edits to an existing issue follow [[feedback_issue_edits_are_joshs]]; comments follow [[feedback_comment_only_when_asked]].
