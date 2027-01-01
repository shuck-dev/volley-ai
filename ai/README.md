# ai/

Coordination for AI agents working on this repo. Not design, not code: operational state.

## Files

- [skills/dispatch/SKILL.md](../skills/dispatch/SKILL.md): which minion takes which work, what every brief carries (the session tier included), the seven-step minion flow, and the "what is in flight" queries that replace the old shared board. **Read before starting any filed work if another agent may be active.**
- [skills/minions/commits.md](skills/minions/commits.md): branch and commit discipline (DCO sign-off, no rebase, no amend, fresh branch after merge, ggut after every change).
- [skills/minions/reviewers.md](skills/minions/reviewers.md): reviewer fan-out by changed path, verdict shape, inline findings, re-review protocol.
- [STYLE.md](STYLE.md): writing style guide for long-form prose (docs, essays, devlogs). Read before drafting any written content.

## Conventions

- One agent per issue, one agent per file. Concurrent writes silently overwrite.
- Escalate to Josh after two different strategies fail on the same issue. Not three.
- Every change needs evidence: tool output or tests, never "looks correct".
- Follow `/home/josh/gamedev/volley/CLAUDE.md` for tool choice and workflow.
