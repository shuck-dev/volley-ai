---
name: feedback_minion_reports_saved_to_scratchpads
description: "A minion's report with no issue to attach to is saved, not committed, into volley-ai/scratchpads/<type>/<YYYY-MM-DD>-<slug>.md (audits/, plans/, research/, sleep/), so a later session reads it without the handoff carrying it. A plan a Linear issue will carry goes in a Linear document on that issue instead. A minion with Write saves its own file and names the path; I save the report for one without. A playtest (a Carnival or one on Josh's go) writes its findings to its audits file one scope area at a time, the moment each is done, so Josh and I read progress mid-run. A handoff points at the file. FIRES when I brief a playtest or any long-running minion that writes its own report."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_on_return
---

**I save each minion report worth reusing into `/home/josh/gamedev/volley-ai/scratchpads/<type>/<YYYY-MM-DD>-<slug>.md`, and I leave it uncommitted.** `scratchpads/` is gitignored in volley-ai, so the file stays local. A later session reads it there without the handoff carrying it.

The scratchpads keep only reports with no issue to attach to. A plan a Linear issue will carry (a refactor plan, an implementation plan, a design survey's recommendation) goes in a Linear document attached to that issue ([[feedback_issue_plans_are_linear_documents]]).

The folder names the report's type. `audits/` holds surveys of how the code stands, `plans/` holds sequenced plans that no issue carries, and `research/` holds the researcher's cited findings. `sleep/` holds only the sleeper's consolidation plans, named `<YYYY-MM-DD>.md`. Its newest file dates the last sleep, which the `sleep` skill's once-a-week limit measures from. A new kind of reusable report gets a folder named for its type.

A minion with a Write tool writes its own file and names the path in its report. For a minion without one (the researcher, the refactor planner, the other read-only agents), I save the report myself on return. A handoff names these files by path, and their content stays in the scratchpad.

**A playtest writes its report as it goes.** A playtest, a Carnival or any playtest on Josh's go, writes its findings to `scratchpads/audits/<YYYY-MM-DD>-<slug>.md` one scope area at a time. Each area lands in the file the moment it is done. Josh and I then read progress mid-run, before the final report arrives. I put this in every playtest minion's brief. Any other long-running minion that writes its own file does the same, one finished section at a time. Josh, 2026-12-14, on a local Carnival playtest minion that held all its findings until its final report: "it should write as it goes".

The challenge keeps reviewer and verifier reports. My synthesis carries reviewer findings onto the PR, and a verifier's verdict holds for one HEAD.

Josh, 2026-12-08: "minion output should be put not committed into volley ai in scratchpads in subfolder under there type so next grus can reference without handoff". That day I had inlined Malachite's save-state audit and the refactor planner's BallManager break-up plan into the handoff as an appendix. They now sit at `scratchpads/audits/2026-12-08-save-state.md` and `scratchpads/plans/2026-12-08-ballmanager-break-up.md`, beside `scratchpads/research/2026-12-08-lfs-survey.md`.

Josh, 2026-12-26, settling this rule against his 2026-12-23 call to keep the research behind each skill: "the ai repo holds the shape not running content". A report is running content, so it stays uncommitted in the scratchpad. A skill or its `history.md` names the report by its scratchpad path ([[feedback_skill_authoring]]).
