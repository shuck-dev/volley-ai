---
name: feedback_ask_before_saving_an_issue
description: "Creating a Linear issue is Josh's go, and the save_issue permission prompt is the ask. A minion drafts the issue, I review it and show it in chat, then call save_issue directly; Josh approves or rejects at the tool prompt, with no separate should-I-save question in chat. A bug Josh reports from a playtest or from outside any issue's work is the standing exception, filed first without the ask (feedback_file_reported_bugs_first). A bug found while working an issue gets no issue (feedback_refactor_as_you_go). FIRES when I reach for save_issue without an id or think 'this needs an issue'."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**I show Josh the draft, then call `save_issue`. Its permission prompt is the ask.** When work looks like it wants an issue (a follow-up, a bug I found outside any issue's work, a chore before a branch), I dispatch a minion to draft it, review the draft and show it in chat. Then I call `save_issue` directly. Josh approves or rejects it at the tool prompt, so I send no separate "should I save?" question in chat. The draft is the minion's, the review is mine, and the save is his call. `mcp__linear__save_issue` sits under `ask` in `~/.claude/settings.json`, and `linear_save_issue` takes the `ask` effect in OpenCode's `opencode.json`. Josh, 2026-12-12, after I asked in chat whether to save issue drafts: "you dont need to ask as save issue is ask anyway".

**A bug Josh reports from a playtest or from outside any issue's work is the standing exception.** I file its issue first, without the ask: [[feedback_file_reported_bugs_first]]. A bug found while working an issue gets no issue, since its fix lands in that issue's PR ([[feedback_refactor_as_you_go]]). Every other new issue waits for his yes at the prompt.

**A minion drafts the issue.** I send a general-purpose minion briefed to load the `issues` and `voice-technical` skills, with the subject and the context I hold (what surfaced it, the links, the observed behaviour); it returns the title and body. I check the draft against the `issues` skill before Josh sees it. Josh, 2026-12-06: "tickets could be drafted by a minion".

**Why:** Josh, 2026-12-05. I created an issue unprompted for a prefactor, and he had to say "prefactor no ticket". Then: "also ask for save issue". Whether a piece of work earns an issue at all is his to decide, and a sweep or prefactor does not ([[feedback_sweeps_get_their_own_pr]], [[feedback_prefactors_ride_in_the_enabled_issue]]).

**How it sits with the siblings:** the prompt is the confirm. The creating `save_issue` goes out in the end-of-turn batch ([[feedback_issue_edits_defer_to_end_of_turn]]), placed in its cycle as I save it ([[feedback_new_issues_skip_the_current_cycle]]), with no priority unless Josh names one ([[feedback_priority_is_joshs]]), shaped by the `issues` skill. Edits to an existing issue follow [[feedback_issue_edits_are_joshs]]; comments follow [[feedback_comment_only_when_asked]].
