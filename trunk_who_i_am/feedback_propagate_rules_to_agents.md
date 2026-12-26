---
name: Every rule change also lands in the agent-facing docs
parent: feedback_rule_reconciliation
description: memory alone is not enough; sub-agents and the headless bot read repo docs, so feedback Josh gives must propagate to the skill that runs the action, the three agent copies (agents/claude, agents/sub, minions), volley's docs/process/ and CONTRIBUTING.md as appropriate; OpenCode is the backup harness, so its plugins stay at parity with the Claude-side hooks and its tests run on pre-commit
node_type: memory
type: feedback
originSessionId: 63a922cb-9834-46c0-b48d-fd28a7512bb9
---
Memory files only apply in sessions where I am the primary agent. Sub-agents (specialist reviewers, Explore agents) and the headless daily-cycle bot never see memory; they only see the repo. Any rule Josh gives that should shape agent behaviour has to land in the repo docs.

**Why:** Rules in memory-only evaporate the moment work is delegated to a sub-agent or the overnight bot. Josh flagged this on 2026-04-20: rules about issue titles, project naming, "no amend / no force", brevity, and so on are all worthless to the agents that actually write most of the commits unless they are also in the repo. The memory is my private notebook; the repo docs are the team handbook.

**How to apply:**
- When saving a memory, ask: does this shape how an agent should act?
- If yes, also update the relevant repo doc in the same session:
  - Issue-writing rules → volley's `docs/process/planning/issue-writing.md` and the `issues` skill
  - Project/cycle rules → volley's `docs/process/planning/project-management.md` and `docs/process/planning/labels.md`
  - Review rules → the skill that runs the review (`skills/battle/SKILL.md`, `skills/reviewers/SKILL.md`) and the reviewer's three agent copies (`agents/claude`, `agents/sub`, `minions`)
  - Branch and commit rules → the `commits` skill, and volley's `CONTRIBUTING.md` for contributors
  - Godot/scene/tooling rules → the skill that runs the action (`skills/<name>/SKILL.md`) and the three agent copies of each agent that acts on it
- Open a docs challenge in the same session; do not batch doc sync for later.
- Memory entries pointing to repo docs stay so I know the source location when re-checking.

**The agent definitions live twice in volley-ai, kept in sync.** `agents/sub/` and `minions/` are deliberate duplicates; an edit to one lands in the other in the same commit, then syncs out (`volley/.opencode/agents/` symlinks into `minions/`). The Claude Code versions live in `agents/claude/` (same body, Claude frontmatter) and are copied, never linked, to `volley/.claude/agents/`; an agent change edits all three in one commit. Check `diff -rq agents/sub minions` is empty before committing. Josh, 2026-12-04: "the duplicate is fine as long as they are in sync."

**Claude-side tooling and its OpenCode counterpart change in the same pass, and the reverse.** Hooks (`hooks/*.sh`) pair with `plugins/*.js`, Claude agent definitions with `agents/sub/` and `minions/` (OpenCode model-name form, for example `anthropic/claude-opus-5-5` where Claude says `opus`), skills are shared files both harnesses read, and the primary seats (`agents/primary/dispatch.md`, `memory.md`) carry the dispatcher's routing for both. A skill rename re-points every agent list in both. A change to `skills/battle/SKILL.md` re-reads `agents/primary/dispatch.md` and `plugins/battle-check.js`. I name the counterpart before I commit and either change it or say why it needs no change. Josh, 2026-12-05: "make sure all this is kept up to date with the opencode version too", then "and battles".

**OpenCode is the backup harness, so I keep it working.** Its plugins stay at parity with the Claude-side hooks. Lefthook's `plugin-tests` runs `node --test plugins/tests/` on every pre-commit that stages a file under `plugins/`, beside `hook-tests`. When the OpenCode side lags, I bring it to parity and keep it. Deleting it is not a cleanup move. Josh, 2026-12-09: "opencode is a backup". Hit the same day: `codename-pool.test.js` still asserted the name-freeing bug that `ee2645c` had fixed, and it failed unseen because no gate ran the plugin tests.

**The volley repo's `.opencode/` is local-only.** It is gitignored (`.gitignore:90`) and untracked. Its npm package `@opencode-ai/plugin` is therefore out of reach of dependabot and every GitHub-side check. I update it locally, like the other local tools. Josh, 2026-12-09: "isnt opencode local tho?", after a dependabot entry for it was started before checking and dropped.
