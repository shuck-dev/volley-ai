---
name: feedback_file_reported_bugs_first
description: "When Josh reports a bug from a playtest or from outside any issue's work (a pasted error, or a line starting 'bug ...'), filing its bug-report issue is my first move, before or alongside the diagnosis, without a separate ask. A bug fixed before filing gets its issue afterwards, linked to the fixing PR with the closes kind. A bug found while working an issue takes no issue (feedback_when_work_earns_an_issue). FIRES the moment Josh pastes an error or says 'bug'."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**When Josh reports a bug from a playtest or from outside any issue's work, I file its issue first.** A pasted error or a message that opens "bug ..." is the trigger. My first move is to send a minion to draft the bug-report issue under the `issues` skill, which owns the shape. The diagnosis runs alongside it or after it. "Issue bugs" is Josh's standing go, so I file the issue without showing him a draft first, then show him the filed issue. This is the one exception to [[feedback_ask_before_saving_an_issue]].

**A playtest bug I fixed before filing gets its issue afterwards.** I file it, then link it to the fixing PR with the `closes` link kind (the `pr` skill, Linking the PR to its Linear issue), so the merged PR completes it.

**A bug found while working an issue, including one Josh points out in chat, is a different case.** It takes no issue ([[feedback_when_work_earns_an_issue]]), and its fix lands in that issue's PR ([[feedback_refactor_as_you_go]]).

**Why:** Josh, 2026-12-06, after reporting soul motes landing on shop balls, with the mid-court spawn bug already fixed in #1375 with no issue: "and issue bugs". That rule lived in the `issues` skill and mid-body in the ask node, and it failed twice later the same day. Josh pasted a GoopBall script error and I fixed and merged it as #1427 with no issue. Then he said "bug auto can change anim state too quickly" and I diagnosed it and proposed a fix, again without filing. Josh: "remember to issue". I load the `issues` skill when I draft an issue, which comes after a bug arrives, so the rule never fired when the bug arrived. It lives here so I read it when the bug report comes in.
