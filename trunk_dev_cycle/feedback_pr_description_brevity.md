---
metadata:
  node_type: memory
name: Keep challenge descriptions as short as possible
parent: feedback_branches_and_prs
description: Challenge bodies are a bullet list of up to five, never a paragraph: one sentence of what, one of why (only if non-obvious), plus any real risks. No session history or narrative padding.
type: feedback
originSessionId: 8ccd039c-e27c-4f2f-888a-5678ecd02dfd
---
metadata:
Earlier feedback said challenge descriptions are narrative, not a changelog of files. That's still true, but "narrative" was over-indexed in practice: bodies grew to three paragraphs with session context, self-justification, and meta-commentary on why the rule was being added. Josh wants the same info in a fraction of the words.

**Why:** Josh reads every challenge. Long bodies waste his time on content he can infer from the issue or the diff. Every extra paragraph buries the load-bearing claim.

**How to apply:**

Write a bullet list, one sentence each (a single bullet for a really small PR, up to five otherwise), and no paragraphs (Josh, 2026-12-02: "remove the short para part no ambiguity", after a minion's one paragraph ran to five lines). Include:
- **What the challenge does**; one sentence.
- **Why**; only if non-obvious from the issue title.
- **Manual follow-up or risk**; only if present.

Cut:
- Session history ("this came up three times today").
- Rationale that duplicates the issue AC.
- Meta-commentary on why the rule is being added.
- "Test plan" sections (already forbidden by earlier feedback, worth restating).
- Restatements of the commit message.

**Good:**
> - Swapped the release workflow to Linux only; macOS and Windows ship through their own channels.
> - Manual step: mark the `html5-preview` upload "play in browser" on itch once.

**Bad:**
> This challenge addresses the issue where the preview deploy workflow was overwriting release builds on itch. After discussion in the session, we identified that the cleanest approach would be to... (three more paragraphs).

Same information, one third the length. Go with shorter.
