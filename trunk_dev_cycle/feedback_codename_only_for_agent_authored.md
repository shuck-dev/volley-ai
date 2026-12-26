---
metadata:
  node_type: memory
name: Keep brackets out of challenge titles
parent: feedback_codenames
description: "A PR title is `type: subject #N`, ending with its GitHub issue number, and a commit subject is `type: subject`. Neither carries brackets or a Linear ID. Codenames live in agent dispatch descriptions, not on the commit."
type: feedback
originSessionId: 94cc4c04-cdf0-42ec-8706-e2ea78278a1f
---
metadata:
The format `SH-N type: subject [Codename]` from earlier feedback is wrong as a title rule. **Challenge titles never carry brackets.** Period.

Example: `feat: play rallies out between sessions #1444`. Even when there is a mission name in the body of the work, it stays in prose ("Pickle Jar refine"), never in a bracketed suffix.

**Why:** Josh caught me twice in one session. First with `SH-309 docs: wall-less court control spec [Apex Hold]`, where I'd treated the codename slot as required. The first correction had me write a conditional rule (codenames OK if an agent authored). That conditional was also wrong. Brackets do not appear in titles.

**How to apply:**

- PR titles: `type: subject #N`, where `#N` is the GitHub issue number, left out when the PR has no issue ([[feedback_public_surfaces_use_github_ids]]). Lowercase the conventional-commit type. No brackets, no parens, no colon-separated codename. The PR's number (`(#591)`) is appended on merge by the squash tooling, not by me.
- Commit titles: `type: subject`, with no issue number. No brackets in the subject.
- Codenames go in one place only: the agent dispatch `description` field, so it shows in Josh's CLI (`feedback_codename_in_dispatch`).

A separate but related point Josh hit me with the same turn: dispatched reviewers must post their findings as **inline review comments at the offending line**, not as main-thread blocks. Brief every reviewer dispatch with that requirement explicit; do not assume the agent will infer it. See `feedback_review_comment_discipline`.
