---
name: feedback_file_reported_bugs_first
description: "When Josh reports a bug the current branch did not cause (from a playtest, a pasted error, or a line starting 'bug ...'), it goes straight into an issue and waits there. Filing goes through the same ask as any issue: I show the draft in chat and wait for his yes in his next message before the save. Any tracing it needs goes to a minion or into the issue's later work, never into the main chat, and I start no fix unless Josh says so. A bug the current branch caused is fixed on the branch, with no issue. FIRES the moment Josh pastes an error or says 'bug'."
metadata:
  parent: feedback_filing_an_issue
  node_type: memory
  type: feedback
---

**When Josh reports a bug the current branch did not cause, it goes straight into an issue and waits there.** A playtest report, a pasted error or a message that opens "bug ..." is the trigger. My first move is to send a minion to draft the bug-report issue under the `issues` skill, which owns the shape.

**Filing goes through the same ask as any issue.** Reporting a bug is not asking for an issue, so I show the draft in chat and wait for Josh's yes in his next message before I call `CreateIssue`. If he says to file it, I show the text, then save without waiting, unless I had to guess any of its intent ([[feedback_ask_before_saving_an_issue]]).

**Any tracing the bug needs goes to a minion or into the issue's later work.** The main chat stays on the current work. I start no fix unless Josh says so. Where he tells me to fix it before the issue exists, I file the issue afterwards through the same ask. I link it to the fixing PR with the `closes` link kind (the `pr` skill, Linking the PR to its Linear issue), so the merged PR completes it.

**A bug the current branch caused is fixed on the branch.** It takes no issue. A bug I turn up while working an issue lands in that issue's PR the same way ([[feedback_when_work_earns_an_issue]], [[feedback_refactor_as_you_go]]).

**Why:** Josh, 2026-12-06, after reporting soul motes landing on shop balls, with the mid-court spawn bug already fixed in #1375 with no issue: "and issue bugs". Later that day Josh pasted a GoopBall script error and I fixed and merged it as #1427 with no issue. Then he said "bug auto can change anim state too quickly" and I diagnosed it and proposed a fix, again without filing. Josh: "remember to issue". I load the `issues` skill when I draft an issue, which comes after a bug arrives. This rule lives here so I read it when the bug report comes in. On 2026-12-19, on the sfx miss-sound branch, Josh reported a playtest bug: a ball thrown close to the miss zone passes through and back before the miss counts. I traced its cause in the main chat, then filed SH-797 without showing the draft. Josh: "bug goes to minion dont want to clog main chat", then "you should know, bugs not caused by the branch go to issue". He also asked "how did you file, that should be an ask", and confirmed "yes" to removing the file-first exception to the ask that this node used to carry.
