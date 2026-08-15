---
name: feedback_commit_message_format
description: "Volley's commit-msg hooks: .ci/check_commit_msg.sh (global, tracked) plus .ci/local/check_commit_msg.sh (Josh's rules, gitignored)"
metadata:
  node_type: memory
  type: feedback
---

Volley's commit-msg validation is split across two scripts, both wired via lefthook's `commit-msg`
stage. Hitting either by trial and error wastes a round trip; know the split going in.

The whole CI/tooling directory is `.ci/` (dotted, renamed from `ci/` on 2026-08-15 for consistency
with `.github/`: shared build/tooling infrastructure, not project content a human browses).

**`.ci/check_commit_msg.sh`** (tracked, wired in `lefthook.yml`, enforced for every clone):
- Subject is `type: subject` (or `type(scope): subject`, or with a `!` for breaking changes),
  type in {fix, feat, chore, docs, refactor, test, style, perf, build, ci}. Scope parens ARE
  allowed here; only the local script forbids them.
- A `Signed-off-by:` trailer is required (DCO), commit with `-s`, always.

**`.ci/local/check_commit_msg.sh`** (the whole `.ci/local/` directory is gitignored, wired in
`lefthook-local.yml`, this machine only, Josh's personal stricter preferences on top of the
global rules):
- No scope parens: `fix(ci):` is rejected, just `fix:`.
- No `SH-N` ticket prefix in the subject (Linear syncs via branch/PR, not the commit).
- No `[Codename]` tag anywhere in the subject (move it to an `Agent-Role:` trailer if needed).
- **Total message length (every line combined, including all trailers) must be under 300 chars.**
  Raised from 200 to 300 on 2026-08-15 because the standard `Co-Authored-By:` + `Claude-Session:`
  trailers this session appends already run ~130 chars, and `-s` adds a `Signed-off-by:` trailer
  on top (~35-50 chars depending on name/email length), which left almost no room for a subject
  under the old 200 cap. Even at 300 the trailers eat roughly half the budget; keep the subject
  terse and put any real detail in the PR description instead, never in the commit body.

Split happened 2026-08-15: the length cap and the scope/ticket/codename bans used to live in the
one tracked script, enforced globally. Josh wanted only conventional-commit type-shape and DCO
enforced for every clone; the rest is his personal taste, so it moved to the gitignored `.ci/local/`
directory, which he also asked to keep out of commit messages and comments in the tracked repo.

**Why:** Volley keeps commit history terse on purpose and pushes narrative into PR descriptions,
which is where reviewers actually read it. Splitting the hooks keeps that opinionated preference
from being forced on other contributors while still catching it locally for Josh's own commits.

**How to apply:** Before writing a commit message with trailers, budget the subject at roughly
100-120 chars if this machine's lefthook-local.yml is active. If a fuller explanation feels
necessary, that's a signal it belongs in the PR description (`gh pr create --body`), not the commit.
Never reference `.ci/local/` contents or Josh's personal rules in tracked-repo comments or commit
messages; that detail stays out of git entirely.
