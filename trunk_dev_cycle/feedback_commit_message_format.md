---
name: feedback_commit_message_format
description: "Volley's commit-msg hook rules, enforced by ci/check_commit_msg.sh: subject shape, 300-char total cap, DCO sign-off"
metadata:
  node_type: memory
  type: feedback
---

`ci/check_commit_msg.sh` (a lefthook commit-msg hook) rejects commits that don't match Volley's
bare-conventional-commits shape. Hitting this by trial and error wastes a round trip; know it going in.

Rules:
- Subject is `type: subject`, type in {fix, feat, chore, docs, refactor, test, style, perf, build, ci},
  optional `!` for breaking changes. No scope parens (`fix(ci):` is rejected, just `fix:`).
- No `SH-N` ticket prefix in the subject (Linear syncs via branch/PR, not the commit).
- No `[Codename]` tag anywhere in the subject (move it to an `Agent-Role:` trailer if needed).
- **Total message length (every line combined, including all trailers) must be under 300 chars.**
  Raised from 200 to 300 on 2026-08-15 because the standard `Co-Authored-By:` + `Claude-Session:`
  trailers this session appends already run ~130 chars, and `-s` adds a `Signed-off-by:` trailer
  on top (~35-50 chars depending on name/email length), which left almost no room for a subject
  under the old 200 cap. Even at 300 the trailers eat roughly half the budget; keep the subject
  terse and put any real detail in the PR description instead, never in the commit body.
- A `Signed-off-by:` trailer is required (DCO), commit with `-s`, always.

**Why:** Volley keeps commit history terse on purpose and pushes narrative into PR descriptions,
which is where reviewers actually read it. The hook enforces that split mechanically rather than
relying on habit.

**How to apply:** Before writing a commit message with trailers, budget the subject at roughly
100-120 chars. If a fuller explanation feels necessary, that's a signal it belongs in the PR
description (`gh pr create --body`), not the commit.
