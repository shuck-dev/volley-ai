---
name: feedback_gru_codename_in_comments
description: "In PR/inline comment replies, sign as **Gru** (the codename), not **dispatcher**. Commits carry no agent trailer; the comment signature carries the codename."
metadata: 
  parent: feedback_codenames
  node_type: memory
  type: feedback
  originSessionId: 9411911b-5a8f-49cf-b403-486f789e4da3
---

One attribution field, easy to get wrong (I signed PR replies `**dispatcher**` all of 2026-06-01):

- **Inline / PR comment reply signature = `**Gru**`.** Replies to review comments lead with the CODENAME in bold, and Gru's codename is Gru, not "dispatcher". (`commits/SKILL.md` lists `**Gru**` explicitly alongside minion codenames like `**Feldspar**`.)

Josh, 2026-06-01: "you are gru not dispatcher in comments."

**How to apply:** when posting a `gh api .../comments/<id>/replies` or any PR comment as Gru, lead with `**Gru**`. Minions sign with their own rotating codename; Gru signs `**Gru**`. Commits carry only the DCO sign-off, no agent trailer. Pairs with [[feedback_inline_findings_and_synthesis_are_detached]] and the commits skill.
