---
name: feedback_dispatch_tool_by_harness
description: "Which fan-out tool exists depends on the harness: Claude Code sessions have the Agent tool only (no swarm_dispatch/swarm_collect); OpenCode sessions have the swarm tools described in feedback_swarm_dispatch_tools. Check which harness I'm in before assuming a tool exists. On Claude Code a subagent has no Skill tool, so it cannot pass the pr-skill gate: the implementer pushes the branch and reports a drafted title and body, and I open the draft PR under the pr skill and link it in Linear."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_swarm_dispatch_tools
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
---

[[feedback_swarm_dispatch_tools]] describes `swarm_dispatch` / `swarm_collect` with
automatic codename assignment at spawn. That tooling is OpenCode-specific. A Claude
Code session has no such tools, only the plain `Agent` tool, which fans out one
call at a time (or several in one message for parallel independent calls) and does
not assign a codename automatically.

**Why:** hit 2026-07-27 investigating SH-551. I dispatched a root-cause-analyst via
`Agent` and described it by role/task ("Investigate ball drop to rack bug"), not by
codename, because no swarm tool was present to assign one and I hadn't separately
applied [[feedback_codename_in_dispatch]] by hand. Josh: "put in your memory Agent
tool for claude and Swarm for Opencode", the fix is knowing which tool regime I'm
in, not assuming the swarm tools exist everywhere.

**How to apply:**
- Before dispatching, check which tools are actually available this session. If
  `swarm_dispatch`/`swarm_collect` are not present, I'm in Claude Code: use `Agent`.
- On Claude Code, `Agent` has no automatic codename. Apply
  [[feedback_codename_in_dispatch]] manually: pick an unused codename from the pool
  in `plugins/codenames.json` ([[feedback_sub_agent_codenames]])
  and lead the `description` field with it, e.g. "Trillian investigates SH-551 ball
  drop", not "Investigate ball drop to rack bug".
- On OpenCode, use `swarm_dispatch`/`swarm_collect` as documented in
  [[feedback_swarm_dispatch_tools]]; codenames are automatic there.
- If unsure which harness, the tool listing itself is the tell, don't guess from
  memory of a previous session.
- OpenCode is the backup harness, kept at parity with Claude Code rather than
  retired: [[feedback_propagate_rules_to_agents]].

**On Claude Code, I open the challenge; the minion ends at a pushed branch.** The
`pr-skill-gate` hook lets `gh pr create`, and a `gh pr edit` that sets a title or
body, through only when the `pr` skill loaded through the Skill tool within the
last 15 minutes. A subagent dispatched through `Agent` has no Skill tool, so it
can never satisfy the gate. So an implementer brief on Claude Code says: push the
branch with `-u` and report the drafted title and body. I then load the `pr`
skill, open the draft PR (`gh pr create --draft`) with the body written under it,
and link it in Linear; a body edit on an open PR is mine the same way. Hit
2026-12-06: Topaz (SH-84 PR 1) and Zircon (the #1406 body edit) both pushed and
stopped at the gate, and I opened and edited the PRs myself after loading the
`pr` skill. On OpenCode the minion still opens its own draft PR, as the
`dispatch` skill's `opencode.md` says. The `code-style-skill-gate` on `.gd`,
`.gdshader` and `.gdshaderinc` edits needs `code-style` and `code-comments`, each
loaded within the last hour. A `.tscn` edit needs only `code-style`. The gate also
stamps on a Read of a skill's `SKILL.md`, so a subagent passes it by reading each
skill it needs, and each agent's stamps are its own.
