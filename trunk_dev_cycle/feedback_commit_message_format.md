---
name: feedback_commit_message_format
description: "Volley's commit-msg hooks: .ci/check_commit_msg.sh (global, tracked) plus .ci/local/check_commit_msg.sh (Josh's rules, gitignored). Also the trailers, with the Co-authored-by credit for the artist an asset issue is assigned to."
metadata:
  node_type: memory
  type: feedback
  parent: trunk_dev_cycle
---

Volley's commit-msg validation is split across two scripts, both wired via lefthook's `commit-msg`
stage. Hitting either by trial and error wastes a round trip; know the split going in.

The whole CI/tooling directory is `.ci/` (dotted, renamed from `ci/` on 2026-08-15 for consistency
with `.github/`: shared build/tooling infrastructure, not project content a human browses).

**`.ci/check_commit_msg.sh`** (tracked, wired in `lefthook.yml`, enforced for every clone):
- A `Signed-off-by:` trailer is required (DCO), commit with `-s`, always. That is the only rule
  enforced globally now; subject format is entirely a local preference (below).

**`.ci/local/check_commit_msg.sh`** (the whole `.ci/local/` directory is gitignored, wired in
`lefthook-local.yml`, this machine only, Josh's personal stricter preferences on top of the
global DCO check):
- Subject is `type: subject`, type in {fix, feat, chore, docs, refactor, test, style, perf, build,
  ci, asset, writing, audio, tune}, optional `!` for breaking changes. No scope parens: `fix(ci):` is rejected, just `fix:`.
- No `SH-N` issue prefix in the subject (Linear syncs via the PR link, not the commit).
- No `[Codename]` tag anywhere in the subject.
- **Total message length (every line combined, including all trailers) must be under 300 chars.**
  I keep the subject terse, and any real detail goes in the PR body.

**The sign-off is the only trailer, except on an artist's asset work.** When an asset issue is assigned to
one of the artists, each `asset:` commit for it also carries `Co-authored-by: <Linear name> <<slug>@artist.invalid>`.
I read the name live from the issue's assignee (`RetrieveEntities` on the User, selecting `name`).
An issue assigned to Josh or to no one gets no such trailer.
Josh, 2027-01-01: "for asset commits add the colab trailer depending on", then their addresses, then "on issue assigned to".
Josh, 2027-01-01, when I asked whether the artists are happy for their email to be public in commits, and what name to
credit: "2 scrub email leave name".

Gru's additions, not Josh's words:
- The slug is the Linear name in lower case with hyphens, so a made-up Jane Doe is
  `Co-authored-by: Jane Doe <jane-doe@artist.invalid>`. The artist's real address never goes in a commit.
- GitHub counts a co-author only with something in the email slot, and `.invalid` is reserved, so it matches no
  account. A `users.noreply.github.com` address could credit a stranger. Release Drafter tells people without
  accounts apart by email, so each artist's slug differs.
- The line ends the message I write, after a blank line, or git reads it as body text. `-s` adds the sign-off
  below it in the same block, with no blank line between the two.
- It goes on the branch commits, because volley's squash message is built from them, and it counts towards the 300.
- It credits a person who made the art, never an AI agent or a codename.
- A minion cannot guess it, so my brief for asset work gives the whole line.

Split happened 2026-08-15: originally the whole ruleset (type-shape, length cap, scope/issue/
codename bans, DCO) lived in one tracked script, enforced globally. First cut moved everything
except type-shape and DCO to the gitignored `.ci/local/` directory. Josh then asked to reduce the
global check further, to DCO sign-off only, so type-shape moved to local too; global now enforces
nothing about subject content at all. He also asked to keep `.ci/local/` contents and his personal
rules out of commit messages and comments in the tracked repo.

**Why:** Volley keeps commit history terse on purpose and pushes narrative into PR descriptions,
which is where reviewers actually read it. Splitting the hooks keeps that opinionated preference
from being forced on other contributors while still catching it locally for Josh's own commits.

**How to apply:** Before writing a commit message with trailers, budget the subject at roughly
100-120 chars if this machine's lefthook-local.yml is active. That budget is for branch commits. A
PR title takes at most 50 before its issue number ([[feedback_pr_description_brevity]]). If a fuller explanation feels
necessary, that's a signal it belongs in the PR description (`gh pr create --body`), not the commit.
Never reference `.ci/local/` contents or Josh's personal rules in tracked-repo comments or commit
messages; that detail stays out of git entirely.
