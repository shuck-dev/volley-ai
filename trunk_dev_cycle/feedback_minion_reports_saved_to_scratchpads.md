---
name: feedback_minion_reports_saved_to_scratchpads
description: "A minion's report with no ticket to attach to is saved, not committed, into volley-ai/scratchpads/<type>/<YYYY-MM-DD>-<slug>.md (audits/, plans/, research/, sleep/), so a later session reads it without the handoff carrying it. A plan a Linear ticket will carry goes in a Linear document on that ticket instead. A minion with Write saves its own file and names the path; I save the report for one without. A handoff points at the file."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_on_return
---

**I save each minion report worth reusing into `/home/josh/gamedev/volley-ai/scratchpads/<type>/<YYYY-MM-DD>-<slug>.md`, and I leave it uncommitted.** `scratchpads/` is gitignored in volley-ai, so the file stays local. A later session reads it there without the handoff carrying it.

The scratchpads keep only reports with no ticket to attach to. A plan a Linear ticket will carry (a refactor plan, an implementation plan, a design survey's recommendation) goes in a Linear document attached to that ticket ([[feedback_ticket_plans_are_linear_documents]]).

The folder names the report's type. `audits/` holds surveys of how the code stands, `plans/` holds sequenced plans that no ticket carries, and `research/` holds the researcher's cited findings. `sleep/` holds only the sleeper's consolidation plans, named `<YYYY-MM-DD>.md`. Its newest file dates the last sleep, which the `sleep` skill's once-a-week limit measures from. A new kind of reusable report gets a folder named for its type.

A minion with a Write tool writes its own file and names the path in its report. For a minion without one (the researcher, the refactor planner, the other read-only agents), I save the report myself on return. A handoff names these files by path, and their content stays in the scratchpad.

The challenge keeps reviewer and verifier reports. My synthesis carries reviewer findings onto the PR, and a verifier's verdict holds for one HEAD.

Josh, 2026-12-08: "minion output should be put not committed into volley ai in scratchpads in subfolder under there type so next grus can reference without handoff". That day I had inlined Malachite's save-state audit and the refactor planner's BallManager break-up plan into the handoff as an appendix. They now sit at `scratchpads/audits/2026-12-08-save-state.md` and `scratchpads/plans/2026-12-08-ballmanager-break-up.md`, beside `scratchpads/research/2026-12-08-lfs-survey.md`.
